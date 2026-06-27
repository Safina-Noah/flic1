import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:http/http.dart' as http;

class ArcadeGameScreen extends StatelessWidget {
  const ArcadeGameScreen({super.key});

  // 백엔드 JavaScript로 만든 resetGame 함수 호출
  Future<void> _handleReset() async {
    const String resetUrl = "https://us-central1-fir-flutter-codelab-32272.cloudfunctions.net/resetGame";
    try {
      final response = await http.post(Uri.parse(resetUrl));
      if (response.statusCode == 200) {
        debugPrint("게임 초기화 성공 (Firestore 데이터 리셋 완료)");
      } else {
        debugPrint("초기화 실패 상태코드: ${response.statusCode}");
      }
    } catch (e) {
      debugPrint("네트워크 리셋 에러: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance.collection('game_state').doc('arcade').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return Center(child: Text("에러: ${snapshot.error}"));
          if (!snapshot.hasData || !snapshot.data!.exists) {
            return const Center(child: Text("데이터 로딩 중...", style: TextStyle(color: Colors.grey)));
          }
          
          var gameData = snapshot.data!.data() as Map<String, dynamic>;
          List<dynamic> board = gameData['board'];
          int p1Pos = gameData['players']['player1']['currentPos'];
          int p2Pos = gameData['players']['player2']['currentPos'];
          String turn = gameData['turn'];
          String status = gameData['status'];
          String? winner = gameData['winner'];

          return Center(
            child: Container(
              width: 600,
              padding: const EdgeInsets.all(32.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    "FLIC ARCADE STAGE", 
                    style: TextStyle(fontSize: 36, fontWeight: FontWeight.bold, color: Colors.amber)
                  ),
                  const SizedBox(height: 24),
                  
                  // 현재 게임 상태 바 (진행중 vs 종료)
                  status == "finished" 
                    ? _buildWinnerBanner(winner)
                    : _buildTurnIndicator(turn),
                    
                  const SizedBox(height: 16),
                  
                  // 다시하기(RESET) 버튼
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.amber[700],
                        foregroundColor: Colors.black,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: _handleReset,
                      icon: const Icon(Icons.refresh, fontWeight: FontWeight.bold),
                      label: const Text("RESET GAME (다시하기)", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    ),
                  ),
                  
                  const SizedBox(height: 32),
                  
                  // 3x3 틱택토 격자판
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                    ),
                    itemCount: 9,
                    itemBuilder: (context, index) {
                      int owner = board[index];
                      // 게임이 완전히 끝났을 때는 화면에 커서가 돌아다니지 않도록 제어
                      bool showP1Cursor = (status == "playing" && p1Pos == index);
                      bool showP2Cursor = (status == "playing" && p2Pos == index);
                      return _buildBoardTile(owner, showP1Cursor, showP2Cursor, status == "finished");
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildTurnIndicator(String turn) {
    final isP1 = (turn == "player1");
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        color: isP1 ? Colors.red.withOpacity(0.15) : Colors.blue.withOpacity(0.15),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isP1 ? Colors.redAccent : Colors.blueAccent, width: 2),
      ),
      child: Center(
        child: Text(
          isP1 ? "PLAYER 1 TURN (RED)" : "PLAYER 2 TURN (BLUE)",
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: isP1 ? Colors.redAccent : Colors.blueAccent),
        ),
      ),
    );
  }

  Widget _buildWinnerBanner(String? winner) {
    String text = "DRAW GAME!";
    Color bannerColor = Colors.grey;
    if (winner == "player1") {
      text = "🏆 PLAYER 1 WINS! 🏆";
      bannerColor = Colors.redAccent;
    } else if (winner == "player2") {
      text = "🏆 PLAYER 2 WINS! 🏆";
      bannerColor = Colors.blueAccent;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        color: bannerColor.withOpacity(0.3),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: bannerColor, width: 3),
      ),
      child: Center(
        child: Text(
          text,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white),
        ),
      ),
    );
  }

  Widget _buildBoardTile(int owner, bool hasP1Cursor, bool hasP2Cursor, bool isFinished) {
    return Container(
      decoration: BoxDecoration(
        color: owner == 1 
            ? Colors.red.withOpacity(0.05) 
            : (owner == 2 ? Colors.blue.withOpacity(0.05) : (isFinished ? const Color(0xFF151515) : const Color(0xFF1E1E1E))),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: owner == 1 ? Colors.red.withOpacity(0.5) : (owner == 2 ? Colors.blue.withOpacity(0.5) : Colors.grey[800]!),
          width: 2
        ),
      ),
      child: Stack(
        children: [
          Center(
            child: Text(
              owner == 1 ? "X" : (owner == 2 ? "O" : ""),
              style: TextStyle(
                  fontSize: 56, 
                  fontWeight: FontWeight.w900, 
                  color: isFinished ? (owner == 1 ? Colors.red.withOpacity(0.3) : Colors.blue.withOpacity(0.3)) : (owner == 1 ? Colors.redAccent : Colors.blueAccent)
              ),
            ),
          ),
          if (hasP1Cursor)
            Positioned(
              top: 10, left: 10,
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                child: const Text("1", style: TextStyle(fontSize: 10, color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ),
          if (hasP2Cursor)
            Positioned(
              top: 10, right: 10,
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: const BoxDecoration(color: Colors.blue, shape: BoxShape.circle),
                child: const Text("2", style: TextStyle(fontSize: 10, color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ),
        ],
      ),
    );
  }
}