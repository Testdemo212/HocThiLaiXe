import 'package:flutter/material.dart';
import '../../../core/theme/glass_theme.dart';
import '../widgets/traffic_mascot.dart';

class RoomLobbyScreen extends StatefulWidget {
  final String roomName;
  final String joinCode;
  final bool isHost;
  const RoomLobbyScreen({super.key, required this.roomName, required this.joinCode, required this.isHost});
  @override
  State<RoomLobbyScreen> createState() => _RoomLobbyScreenState();
}

class _RoomLobbyScreenState extends State<RoomLobbyScreen> {
  final List<Map<String, dynamic>> _players = [
    {'name': 'Thầy Hùng', 'mascot': MascotType.canhSat, 'isHost': true},
    {'name': 'Minh Anh', 'mascot': MascotType.camDiNguocChieu, 'isHost': false},
    {'name': 'Bảo Nam', 'mascot': MascotType.nguyHiem, 'isHost': false},
    {'name': 'Cô Vy', 'mascot': MascotType.chiDan, 'isHost': false},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(appBar: AppBar(title: const Text('Phòng chờ'), automaticallyImplyLeading: false), body: Container(decoration: const BoxDecoration(gradient: GlassColors.bgGradient), child: Column(children: [
      Padding(padding: const EdgeInsets.all(20), child: GlassCard(child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(widget.roomName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)), Text('Mã: ${widget.joinCode}', style: const TextStyle(color: GlassColors.primary, letterSpacing: 2))]), Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6), decoration: BoxDecoration(color: GlassColors.success.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(20)), child: Text('${_players.length}/10', style: const TextStyle(color: GlassColors.success, fontWeight: FontWeight.bold)))]))),
      Expanded(child: Center(child: Transform(alignment: Alignment.center, transform: Matrix4.identity()..setEntry(3, 2, 0.001)..rotateX(0.3), child: Stack(alignment: Alignment.center, children: [Positioned(top: 20, child: _buildTeacherDesk()), Positioned(top: 120, child: Column(children: [Row(mainAxisSize: MainAxisSize.min, children: [_buildDesk(1), const SizedBox(width: 60), _buildDesk(2)]), const SizedBox(height: 50), Row(mainAxisSize: MainAxisSize.min, children: [_buildDesk(3), const SizedBox(width: 60), _buildDesk(4)])]))])))),
      Padding(padding: const EdgeInsets.all(20), child: SizedBox(width: double.infinity, height: 55, child: ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: widget.isHost ? GlassColors.primary : Colors.white24, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))), onPressed: widget.isHost ? () {} : null, child: Text(widget.isHost ? 'BẮT ĐẦU THI' : 'ĐANG CHỜ...', style: TextStyle(fontWeight: FontWeight.bold, color: widget.isHost ? Colors.black : Colors.white54))))),
    ])));
  }

  Widget _buildTeacherDesk() => Column(children: [Container(width: 120, height: 40, decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.3), border: Border.all(color: GlassColors.primary), borderRadius: BorderRadius.circular(8)), child: const Center(child: Text('BỤC GIẢNG', style: TextStyle(fontSize: 10, color: GlassColors.primary)))), Transform.translate(offset: const Offset(0, -15), child: _buildAvatar(_players[0]['mascot'], _players[0]['name'], true))]);

  Widget _buildDesk(int index) {
    bool hasPlayer = index < _players.length && !_players[index]['isHost'];
    return Column(children: [if (hasPlayer) Transform.translate(offset: const Offset(0, -15), child: _buildAvatar(_players[index]['mascot'], _players[index]['name'])), if (!hasPlayer) const SizedBox(height: 40), Container(width: 70, height: 30, decoration: BoxDecoration(color: Colors.white.withValues(alpha: hasPlayer ? 0.1 : 0.05), border: Border.all(color: hasPlayer ? Colors.white54 : Colors.white24), borderRadius: BorderRadius.circular(8)), child: !hasPlayer ? const Icon(Icons.add, color: Colors.white24) : null)]);
  }

  Widget _buildAvatar(MascotType mascot, String name, [bool isHost = false]) => Column(children: [TrafficMascot(type: mascot, size: 35, isBouncing: true), const SizedBox(height: 4), Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2), decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.6), borderRadius: BorderRadius.circular(4), border: isHost ? Border.all(color: Colors.amber) : null), child: Text(name, style: TextStyle(fontSize: 10, color: isHost ? Colors.amber : Colors.white70))) ]);
}
