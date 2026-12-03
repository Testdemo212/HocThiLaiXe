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
    subtitle: 'Website Cục Cảnh sát giao thông: nhập biển số xe để xem phương tiện vi phạm.',
    url: 'https://www.csgt.vn',
    icon: Icons.camera_alt_rounded,
    color: Color(0xFFEF4444),
  ),
  UtilityLink(
    title: 'Hồ sơ & kết quả sát hạch',
    subtitle: 'Cổng Dịch vụ công quốc gia: theo dõi tiến độ hồ sơ giấy phép lái xe. '
        'Điểm buổi thi do trung tâm sát hạch hoặc cơ sở đào tạo nơi bạn thi công bố.',
    url: 'https://dichvucong.gov.vn',
    icon: Icons.fact_check_rounded,
    color: Color(0xFF14B8A6),
  ),
  UtilityLink(
    title: 'Ứng dụng VNeTraffic',
    subtitle: 'Ứng dụng giao thông của Bộ Công an trên Google Play: tra cứu thông tin giao thông, phương tiện.',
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
