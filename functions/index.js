const { onRequest } = require("firebase-functions/v2/https");
const { initializeApp } = require("firebase-admin/app");
const { getFirestore } = require("firebase-admin/firestore");
const logger = require("firebase-functions/logger");

initializeApp();
const db = getFirestore();
db.settings({ ignoreUndefinedProperties: true });

exports.flicTrigger = onRequest({ cors: true }, async (req, res) => {
  if (req.method !== "POST") {
    return res.status(405).send("Method Not Allowed");
  }

  try {
    let data = req.body;
    if (typeof data === "string") {
      data = JSON.parse(data);
    }

    const bdaddr = data.bdaddr || "unknown";
    const serialNumber = data.serialNumber || "unknown";
    const buttonNumber = data.buttonNumber || 1; 
    const clickType = data.clickType || "unknown";
    const gesture = data.gesture || "none";
    const battery = data.batteryStatus !== undefined ? data.batteryStatus : null;

    let buttonName = `flic_device_${serialNumber}`;

    logger.info(`[Duo] 버튼:${buttonNumber} | 클릭:${clickType} | 제스처:${gesture}`);

    await db.collection("flic_duo_events").doc(buttonName).collection("clicks").add({
      bdaddr: bdaddr,
      serialNumber: serialNumber,
      buttonNumber: buttonNumber,
      clickType: clickType,
      gesture: gesture,
      battery: battery,
      timestamp: new Date()
    });

    return res.status(200).json({ status: "success", message: "Recorded" });

  } catch (error) {
     logger.error("클라우드 함수 내부 에러:", error);
    return res.status(500).json({ 
      status: "error", 
      message: error.message 
    });
  }
});