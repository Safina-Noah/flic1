import { initializeApp } from 'firebase-admin/app';
import { getFirestore } from 'firebase-admin/firestore';
import * as functions from 'firebase-functions';
import corsFromModule from 'cors';

const cors = corsFromModule({ origin: true });
const app = initializeApp();
const db = getFirestore(app);

// 틱택토 승리 매트릭스 배열
const WINNING_COMBINATIONS = [
  [0, 1, 2], [3, 4, 5], [6, 7, 8], // 가로
  [0, 3, 6], [1, 4, 7], [2, 5, 8], // 세로
  [0, 4, 8], [2, 4, 6]             // 대각선
];

// 순수 자바스크립트 규격 승리 판정 헬퍼 함수
function checkWinner(board) {
  for (let i = 0; i < WINNING_COMBINATIONS.length; i++) {
    const [a, b, c] = WINNING_COMBINATIONS[i];
    if (board[a] !== 0 && board[a] === board[b] && board[a] === board[c]) {
      return board[a]; // 승리한 플레이어 번호(1 또는 2) 반환
    }
  }
  return 0; // 아직 승리자 없음
}

// Flic 버튼 신호 수신 및 실시간 게임 상태 연산 핸들러
export const handleFlicEvent = functions.https.onRequest((req, res) => {
  return cors(req, res, async () => {
    if (req.method !== 'POST') {
      res.status(405).send('Method Not Allowed');
      return;
    }

    console.log("Functions 수신 성공! 바디 데이터:", req.body);

    const { playerId, buttonType, clickType } = req.body;
    const gameRef = db.collection("game_state").doc("arcade");
    
    try {
      await db.runTransaction(async (transaction) => {
        const gameDoc = await transaction.get(gameRef);
        if (!gameDoc.exists) throw new Error("Game state missing");

        const gameData = gameDoc.data();
        
        // 이미 게임이 끝났거나 본인 턴이 아니면 모든 조작 인터럽트 차단
        if (gameData.status !== "playing" || gameData.turn !== playerId) return;

        let currentPos = gameData.players[playerId].currentPos;
        let board = [...gameData.board];
        let status = gameData.status;
        let winner = gameData.winner;
        let nextTurn = gameData.turn;

        // 1. 커서 이동 세부 로직 분기
        if (clickType === "SingleClick") {
          if (buttonType === "single") {
            // Player 1 (Single): 클릭당 전체 인덱스 순차 무빙 (+1)
            currentPos = (currentPos + 1) % 9;
          } else if (buttonType === "duo") {
            // Player 2 (Duo - SingleClick): 아래로 한 칸 이동 (y축 제어)
            let x = currentPos % 3;
            let y = Math.floor(currentPos / 3);
            y = (y + 1) % 3;
            currentPos = y * 3 + x;
          }
        } 
        else if(clickType === "DoubleClick") {
            let x = currentPos % 3;
            let y = Math.floor(currentPos / 3);
            y = (y + 1) % 3;
            currentPos = y * 3 + x;
        }
        // 추후 빅/스몰 버튼 구분 개발 위해 주석화
        // else if (clickType === "DoubleClick" && buttonType === "duo") {
        //   // Player 2 (Duo - DoubleClick): 우측으로 한 칸 이동 (x축 제어)
        //   let x = currentPos % 3;
        //   let y = Math.floor(currentPos / 3);
        //   x = (x + 1) % 3;
        //   currentPos = y * 3 + x;
        // } 
        // 2. 영역 점령 세부 로직 분기 (Hold)
        else if (clickType === "Hold") {
          if (board[currentPos] === 0) {
            board[currentPos] = playerId === "player1" ? 1 : 2;
            
            // 점령 즉시 3줄 완성도 체크 연산 수행
            const winningPlayerNum = checkWinner(board);
            if (winningPlayerNum !== 0) {
              status = "finished";
              winner = winningPlayerNum === 1 ? "player1" : "player2";
            } else if (!board.includes(0)) {
              // 보드가 다 찼는데 승리자가 없다면 무승부 처리
              status = "finished";
              winner = "draw";
            } else {
              // 승부가 나지 않았다면 상대방에게 정상적으로 턴 토스
              nextTurn = playerId === "player1" ? "player2" : "player1";
            }
          }
        }

        const updatePayload = {
          board: board,
          status: status,
          winner: winner,
          turn: nextTurn
        };
        
        updatePayload["players." + playerId + ".currentPos"] = currentPos;

        transaction.update(gameRef, updatePayload);
      });

      res.status(200).send({ success: true });
    } catch (error) {
      console.error("에러 발생:", error);
      res.status(500).send(error.toString());
    }
  });
});

// 게임을 완전히 제로 상태로 되돌리는 다시하기 API 엔드포인트
export const resetGame = functions.https.onRequest((req, res) => {
  return cors(req, res, async () => {
    const gameRef = db.collection("game_state").doc("arcade");
    try {
      await gameRef.set({
        board: [0, 0, 0, 0, 0, 0, 0, 0, 0],
        status: "playing",
        turn: "player1",
        winner: null,
        players: {
          player1: { buttonType: "single", currentPos: 0 },
          player2: { buttonType: "duo", currentPos: 0 }
        }
      });
      res.status(200).send({ success: true, message: "Game reset successful." });
    } catch (error) {
      res.status(500).send(error.toString());
    }
  });
});