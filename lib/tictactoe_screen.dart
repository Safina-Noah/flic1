import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:http/http.dart' as http;

class ArcadeGameScreen extends StatefulWidget {
  const ArcadeGameScreen({super.key});

  @override
  State<ArcadeGameScreen> createState() => _ArcadeGameScreenState();
}

class _ArcadeGameScreenState extends State<ArcadeGameScreen> {
  @override
  void initState() {
    super.initState();
    // 앱을 실행하면 자동으로 게임 초기화 API 호출
    _handleReset();
  }

  // 백엔드 JavaScript로 만든 resetGame 함수 호출
  Future<void> _handleReset() async {
    const String resetUrl =
        "https://us-central1-fir-flutter-codelab-32272.cloudfunctions.net/resetGame";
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
      backgroundColor: const Color(0xFF0F0F1A), // 어두운 테마 배경색
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection('game_state')
            .doc('arcade')
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError)
            return Center(
              child: Text(
                "에러: ${snapshot.error}",
                style: const TextStyle(color: Colors.red),
              ),
            );
          if (!snapshot.hasData || !snapshot.data!.exists) {
            return const Center(
              child: Text("데이터 로딩 중...", style: TextStyle(color: Colors.grey)),
            );
          }

          var gameData = snapshot.data!.data() as Map<String, dynamic>;
          List<dynamic> board = gameData['board'];
          int p1Pos = gameData['players']['player1']['currentPos'];
          int p2Pos = gameData['players']['player2']['currentPos'];
          String turn = gameData['turn'];
          String status = gameData['status'];
          String? winner = gameData['winner'];

          return Center(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(vertical: 16.0),
                child: Container(
                  //width: 420,
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Column(
                        children: [
                          Text(
                            "Player 1",
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: const Color.fromARGB(255, 255, 7, 7),
                              letterSpacing: 1.5,
                            ),
                          ),
                          SizedBox(height: 15,),
                          SizedBox(
                            width: 200,
                            child: _userProfile("홍길동", 14, 8),
                          ),
                        ],
                      ),
                      SizedBox(width: 100),
                      SizedBox(
                        width: 420,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text(
                              "SIMPLY ACTIVE MINI GAME",
                              style: TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.bold,
                                color: Colors.amber,
                                letterSpacing: 1.5,
                              ),
                            ),
                            const SizedBox(height: 16),

                            // 현재 게임 상태 바 (진행중 vs 종료)
                            status == "finished"
                                ? _buildWinnerBanner(winner)
                                : _buildTurnIndicator(turn),

                            const SizedBox(height: 12),

                            // 다시하기(RESET) 버튼
                            SizedBox(
                              width: double.infinity,
                              height: 45,
                              child: ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.amber[700],
                                  foregroundColor: Colors.black,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                onPressed: _handleReset,
                                icon: const Icon(
                                  Icons.refresh,
                                  fontWeight: FontWeight.bold,
                                  size: 18,
                                ),
                                label: const Text(
                                  "RESET GAME (다시하기)",
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),

                            const SizedBox(height: 20),

                            // 3x3 틱택토 격자판
                            GridView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              gridDelegate:
                                  const SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: 3,
                                    mainAxisSpacing: 10,
                                    crossAxisSpacing: 10,
                                  ),
                              itemCount: 9,
                              itemBuilder: (context, index) {
                                int owner = board[index];
                                // 현재 차례인 플레이어의 커서만 활성화하여 시각적 혼동 방지
                                bool showP1Cursor =
                                    (status == "playing" &&
                                    turn == "player1" &&
                                    p1Pos == index);
                                bool showP2Cursor =
                                    (status == "playing" &&
                                    turn == "player2" &&
                                    p2Pos == index);
                                return _buildBoardTile(
                                  owner,
                                  showP1Cursor,
                                  showP2Cursor,
                                  status == "finished",
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                      SizedBox(width: 100),
                      Column(
                        children: [
                          Text(
                            "Player 2",
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: const Color.fromARGB(255, 61, 7, 255),
                              letterSpacing: 1.5,
                            ),
                          ),
                          SizedBox(height: 15),
                          SizedBox(
                            width: 200,
                            child: _userProfile("김수로", 26, 20),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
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
        color: isP1
            ? Colors.red.withOpacity(0.1)
            : Colors.blue.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isP1
              ? Colors.redAccent.withOpacity(0.8)
              : Colors.blueAccent.withOpacity(0.8),
          width: 2,
        ),
      ),
      child: Center(
        child: Text(
          isP1 ? "PLAYER 1 TURN (RED)" : "PLAYER 2 TURN (BLUE)",
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: isP1 ? Colors.redAccent : Colors.blueAccent,
          ),
        ),
      ),
    );
  }

  Widget _userProfile(String username, int played, int wins) {
    return Container(
      width: 100,
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E2A),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.amber.withOpacity(0.5), width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.amber.withOpacity(0.15),
            blurRadius: 12,
            spreadRadius: 1,
          ),
        ],
      ),

      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // 유저 이름
          Text(
            username,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 12),

          // 프로필 이미지
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.blueAccent, width: 2),
            ),

            child: ClipOval(
              child: Image.asset(
                "assets/images/profile.png",
                fit: BoxFit.cover,

                // 아직 이미지 없을 때 대비
                errorBuilder: (context, error, stackTrace) {
                  return const Icon(
                    Icons.person,
                    size: 36,
                    color: Colors.white54,
                  );
                },
              ),
            ),
          ),

          const SizedBox(height: 14),

          // 플레이 수
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.sports_esports, size: 14, color: Colors.amber),
              const SizedBox(width: 4),
              Text(
                "플레이 수 : $played",
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),

          const SizedBox(height: 6),

          // 승리 수
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.emoji_events,
                size: 14,
                color: Colors.greenAccent,
              ),
              const SizedBox(width: 4),
              Text(
                "승리: $wins",
                style: const TextStyle(
                  color: Colors.greenAccent,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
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
        color: bannerColor.withOpacity(0.2),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: bannerColor, width: 3),
      ),
      child: Center(
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
      ),
    );
  }

  Widget _buildBoardTile(
    int owner,
    bool hasP1Cursor,
    bool hasP2Cursor,
    bool isFinished,
  ) {
    final bool hasCursor = hasP1Cursor || hasP2Cursor;

    // 플레이어 커서 유무에 따른 그라데이션 테두리 색상 선언
    Gradient? borderGradient;
    if (hasP1Cursor && hasP2Cursor) {
      borderGradient = const LinearGradient(
        colors: [Colors.redAccent, Colors.blueAccent],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );
    } else if (hasP1Cursor) {
      borderGradient = const LinearGradient(
        colors: [Colors.redAccent, Colors.orangeAccent],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );
    } else if (hasP2Cursor) {
      borderGradient = const LinearGradient(
        colors: [Colors.blueAccent, Colors.purpleAccent],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );
    }

    final innerDecoration = BoxDecoration(
      color: owner == 1
          ? Colors.red.withOpacity(0.05)
          : (owner == 2
                ? Colors.blue.withOpacity(0.05)
                : (isFinished
                      ? const Color(0xFF15151B)
                      : const Color(0xFF1E1E2A))),
      borderRadius: BorderRadius.circular(hasCursor ? 8 : 12),
    );

    final tileContent = Center(
      child: Text(
        owner == 1 ? "X" : (owner == 2 ? "O" : ""),
        style: TextStyle(
          fontSize: 40,
          fontWeight: FontWeight.w900,
          color: isFinished
              ? (owner == 1
                    ? Colors.red.withOpacity(0.3)
                    : Colors.blue.withOpacity(0.3))
              : (owner == 1 ? Colors.redAccent : Colors.blueAccent),
        ),
      ),
    );

    if (borderGradient != null) {
      return Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: borderGradient,
          boxShadow: [
            BoxShadow(
              color: (hasP1Cursor && hasP2Cursor)
                  ? Colors.purpleAccent.withOpacity(0.3)
                  : (hasP1Cursor
                        ? Colors.redAccent.withOpacity(0.3)
                        : Colors.blueAccent.withOpacity(0.3)),
              blurRadius: 10,
              spreadRadius: 1,
            ),
          ],
        ),
        padding: const EdgeInsets.all(3.5), // 테두리 두께
        child: Container(decoration: innerDecoration, child: tileContent),
      );
    } else {
      return Container(
        decoration: BoxDecoration(
          color: owner == 1
              ? Colors.red.withOpacity(0.05)
              : (owner == 2
                    ? Colors.blue.withOpacity(0.05)
                    : (isFinished
                          ? const Color(0xFF15151B)
                          : const Color(0xFF1E1E2A))),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: owner == 1
                ? Colors.red.withOpacity(0.5)
                : (owner == 2
                      ? Colors.blue.withOpacity(0.5)
                      : Colors.grey[800]!),
            width: 2,
          ),
        ),
        child: tileContent,
      );
    }
  }
}
