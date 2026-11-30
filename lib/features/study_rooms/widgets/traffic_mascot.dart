import 'package:flutter/material.dart';

enum MascotType { camDiNguocChieu, nguyHiem, chiDan, canhSat }

class TrafficMascot extends StatelessWidget {
  final MascotType type;
  final double size;
  final bool isBouncing;
  const TrafficMascot({super.key, required this.type, this.size = 50.0, this.isBouncing = false});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(tween: Tween(begin: 0.0, end: isBouncing ? 1.0 : 0.0), duration: const Duration(milliseconds: 800), curve: Curves.easeInOutSine, builder: (context, value, child) {
      final offsetY = isBouncing ? (value * 8) * (value > 0.5 ? -1 : 1) : 0.0;
      return Transform.translate(offset: Offset(0, offsetY), child: child);
    }, child: _buildBody());
  }

  Widget _buildBody() {
    switch (type) {
      case MascotType.camDiNguocChieu:
        return Column(mainAxisSize: MainAxisSize.min, children: [Container(width: size, height: size, decoration: BoxDecoration(color: Colors.red.shade700, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: size * 0.1)), child: Center(child: Container(width: size * 0.6, height: size * 0.15, color: Colors.white))), Container(width: size * 0.8, height: size * 1.2, margin: EdgeInsets.only(top: size * 0.1), decoration: BoxDecoration(color: Colors.blue.shade700, borderRadius: BorderRadius.circular(size * 0.2)), child: Icon(Icons.arrow_upward, color: Colors.white, size: size * 0.6))]);
      case MascotType.nguyHiem:
        return Column(mainAxisSize: MainAxisSize.min, children: [Container(width: size * 0.8, height: size * 0.4, decoration: BoxDecoration(color: Colors.blue, borderRadius: BorderRadius.vertical(top: Radius.circular(size * 0.4)))), ClipPath(clipper: TriangleClipper(), child: Container(width: size, height: size * 0.9, color: Colors.amber.shade600, child: Center(child: Padding(padding: EdgeInsets.only(top: size * 0.2), child: Text('!', style: TextStyle(fontSize: size * 0.5, fontWeight: FontWeight.bold)))))), Container(width: size * 0.7, height: size * 0.8, margin: EdgeInsets.only(top: size * 0.1), color: Colors.black87)]);
      case MascotType.chiDan:
        return Column(mainAxisSize: MainAxisSize.min, children: [Container(width: size, height: size, decoration: BoxDecoration(color: Colors.blue.shade600, border: Border.all(color: Colors.white, width: size * 0.05)), child: Center(child: Icon(Icons.pedal_bike, color: Colors.white, size: size * 0.6))), Container(width: size * 0.9, height: size * 1.1, color: Colors.blue.shade800)]);
      case MascotType.canhSat:
        return Column(mainAxisSize: MainAxisSize.min, children: [Container(width: size, height: size, decoration: BoxDecoration(color: Colors.blue.shade800, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2)), child: Center(child: Icon(Icons.local_police, color: Colors.white, size: size * 0.6))), Container(width: size * 0.7, height: size * 1.2, margin: EdgeInsets.only(top: size * 0.1), decoration: BoxDecoration(color: Colors.white, border: Border.all(color: Colors.black, width: 2)), child: Center(child: Text('CSGT', style: TextStyle(fontSize: size * 0.2, color: Colors.black, fontWeight: FontWeight.bold))))]);
    }
  }
}

class TriangleClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) { final path = Path(); path.moveTo(size.width / 2, 0); path.lineTo(size.width, size.height); path.lineTo(0, size.height); path.close(); return path; }
  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => false;
}
