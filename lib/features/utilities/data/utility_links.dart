import 'package:flutter/material.dart';

import '../../../core/legal_sources.dart';

/// An external page opened in the browser. Keep every URL here so the list can
/// be corrected without touching UI code.
class UtilityLink {
  const UtilityLink({
    required this.title,
    required this.subtitle,
    required this.url,
    required this.icon,
    required this.color,
  });

  final String title;
  final String subtitle;
  final String url;
  final IconData icon;
  final Color color;
}

const lookupLinks = <UtilityLink>[
  UtilityLink(
    title: 'Tra cứu phạt nguội',
    subtitle: 'Website Cục Cảnh sát giao thông, mục "Tra cứu phương tiện vi phạm": nhập biển số xe.',
    url: 'https://www.csgt.vn',
    icon: Icons.camera_alt_rounded,
    color: Color(0xFFEF4444),
  ),
  UtilityLink(
    title: 'Ứng dụng VNeTraffic',
    subtitle: 'Ứng dụng của Bộ Công an trên Google Play: tra cứu vi phạm (phạt nguội), phản ánh, tin giao thông.',
    url: 'https://play.google.com/store/apps/details?id=com.ots.c08.vnetraffic',
    icon: Icons.phone_android_rounded,
    color: Color(0xFF3B82F6),
  ),
  UtilityLink(
    title: 'Thông tư 108/2026/TT-BCA',
    subtitle: 'Quy định về sát hạch, cấp giấy phép lái xe, hiệu lực từ 01/07/2026.',
    url: thongTu108Url,
    icon: Icons.gavel_rounded,
    color: Color(0xFFF59E0B),
  ),
];
