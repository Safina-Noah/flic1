import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class FlicButtonLogScreen extends StatelessWidget {
  final String serialNumber; // 조회하고자 하는 Flic 버튼의 시리얼 번호

  const FlicButtonLogScreen({Key? key, required this.serialNumber}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final String buttonDocName = 'flic_device_$serialNumber';

    final CollectionReference clicksRef = FirebaseFirestore.instance
        .collection('flic_duo_events')
        .doc(buttonDocName)
        .collection('clicks');

    return Scaffold(
      appBar: AppBar(title: Text('버튼 로그 ($serialNumber)')),
      body: StreamBuilder<QuerySnapshot>(
        stream: clicksRef.orderBy('timestamp', descending: true).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('에러가 발생했습니다: ${snapshot.error}'));
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data?.docs ?? [];

          if (docs.isEmpty) {
            return const Center(child: Text('아직 클릭 로그가 없습니다.'));
          }

          return ListView.builder(
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final data = docs[index].data() as Map<String, dynamic>;

              final String clickType = data['clickType'] ?? 'unknown';
              final String gesture = data['gesture'] ?? 'none';
              final int buttonNumber = data['buttonNumber'] ?? 1;
              final Timestamp? timestamp = data['timestamp'] as Timestamp?;
              
              // 시간 포맷 변환 (예시)
              final DateTime dateTime = timestamp?.toDate() ?? DateTime.now();

              return ListTile(
                leading: CircleAvatar(
                  child: Text(buttonNumber == 1 ? '큰버튼' : '작은버튼'),
                ),
                title: Text('액션: $clickType (제스처: $gesture)'),
                subtitle: Text('시간: ${dateTime.toLocal()}'),
              );
            },
          );
        },
      ),
    );
  }
}