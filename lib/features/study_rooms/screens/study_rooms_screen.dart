import 'package:flutter/material.dart';
import '../../../core/theme/glass_theme.dart';
import 'room_lobby_screen.dart';

class StudyRoomsScreen extends StatelessWidget {
  const StudyRoomsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return SafeArea(child: Padding(padding: const EdgeInsets.all(20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Lớp Thi Đua', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
      const SizedBox(height: 24),
      GlassCard(opacity: 0.15, child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Row(children: const [Icon(Icons.confirmation_number, color: GlassColors.warning, size: 32), SizedBox(width: 12), Text('Lượt mở phòng', style: TextStyle(fontWeight: FontWeight.bold))]), const Text('5/5', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: GlassColors.success))])),
      const SizedBox(height: 24),
      SizedBox(width: double.infinity, height: 55, child: ElevatedButton.icon(style: ElevatedButton.styleFrom(backgroundColor: GlassColors.primary.withValues(alpha: 0.8), foregroundColor: Colors.black, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RoomLobbyScreen(roomName: 'Phòng của Hùng', joinCode: 'ABC123', isHost: true))), icon: const Icon(Icons.add), label: const Text('TẠO PHÒNG MỚI', style: TextStyle(fontWeight: FontWeight.bold)))),
    ])));
  }
}
