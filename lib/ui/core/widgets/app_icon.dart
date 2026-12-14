import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

enum Symbol {
  history,
  alarm,
  home,
  people,
  user,
  check,
  close,
  arrow,
  bell,
  gift,
  calendar,
  book,
  flame,
  heart,
  award,
  shield,
  flag,
  chevron,
  download,
  camera,
  gallery,
  edit,
  document,
  copy,
  share,
  plus,
  logout,
}

class AppIcon extends StatelessWidget {
  const AppIcon(this.symbol, {super.key, this.color, this.size = 24});
  final Symbol symbol;
  final Color? color;
  final double size;
  static const paths = {
    Symbol.history: '<path d="M3 5v5h5M3.6 10a9 9 0 1 1 1 7M12 7v5l3 2"/>',
    Symbol.alarm:
        '<circle cx="12" cy="13" r="8"/><path d="M12 8v5l3 2M2 6l4-4m12 0 4 4M5 22l2-2m12 2-2-2"/>',
    Symbol.heart:
        '<path d="M20.8 8a4.8 4.8 0 0 0-8.8-2.5A4.8 4.8 0 0 0 3.2 8c0 5 8.8 11 8.8 11s8.8-6 8.8-11Z"/>',
    Symbol.award:
        '<circle cx="12" cy="8" r="5"/><path d="m8.8 12-2 8 5.2-2 5.2 2-2-8"/>',
    Symbol.shield: '<path d="M12 22s7-3 7-10V5l-7-3-7 3v7c0 7 7 10 7 10z"/>',
    Symbol.chevron: '<path d="m9 18 6-6-6-6"/>',
    Symbol.flag: '<path d="M5 22V3m0 1c6-5 8 5 14 0v10c-6 5-8-5-14 0"/>',
    Symbol.download: '<path d="M12 3v12m-5-5 5 5 5-5M4 16v4h16v-4"/>',
    Symbol.flame:
        '<path d="M12 22c-4 0-7-3-7-7 0-2.5 1.3-4.5 3-6 .2 2 1 3 2 3 2-2 2.9-5 2-9 4.2 2.4 7 7.5 7 12a7 7 0 0 1-7 7Z"/><path d="M12 21c-1.7 0-3-1.3-3-3 0-1.6 1.3-2.9 3-4 1.7 1.1 3 2.4 3 4 0 1.7-1.3 3-3 3Z"/>',
    Symbol.share: '<path d="M12 16V3m-4 4 4-4 4 4M6 10H4v11h16V10h-2"/>',
    Symbol.plus: '<path d="M12 5v14M5 12h14"/>',
    Symbol.document: '<path d="M6 3h8l4 4v14H6zM14 3v5h4M9 12h6m-6 4h6"/>',
    Symbol.copy:
        '<rect x="8" y="8" width="12" height="12" rx="2"/><path d="M16 5H6a2 2 0 0 0-2 2v10"/>',
    Symbol.edit: '<path d="m15 5 4 4M4 20l4-1L20 7a2.8 2.8 0 0 0-4-4L4 15Z"/>',
    Symbol.logout: '<path d="M9 4H4v16h5m6-12 4 4-4 4m-6-4h10"/>',
    Symbol.gallery:
        '<rect x="3" y="4" width="18" height="16" rx="2"/><circle cx="8.5" cy="9" r="1.5"/><path d="m21 15-5-5-7 8-2-2-4 4"/>',
    Symbol.camera:
        '<path d="M3 7h4l2-3h6l2 3h4v13H3Z"/><circle cx="12" cy="13" r="4"/>',
    Symbol.home:
        '<path d="m3 10 9-7 9 7v10a1 1 0 0 1-1 1h-5v-7H9v7H4a1 1 0 0 1-1-1Z"/>',
    Symbol.people:
        '<circle cx="9" cy="8" r="3"/><path d="M3 21v-3a6 6 0 0 1 12 0v3M16 5a3 3 0 0 1 0 6m2 4a5 5 0 0 1 3 5"/>',
    Symbol.user:
        '<circle cx="12" cy="8" r="4"/><path d="M4 22v-2a8 8 0 0 1 16 0v2"/>',
    Symbol.check: '<path d="m5 12 4 4L19 6"/>',
    Symbol.close: '<path d="m6 6 12 12M6 18 18 6"/>',
    Symbol.arrow: '<path d="M4 12h16m-6-6 6 6-6 6"/>',
    Symbol.bell:
        '<path d="M18 8a6 6 0 0 0-12 0c0 7-3 7-3 9h18c0-2-3-2-3-9M10 21h4"/>',
    Symbol.gift:
        '<path d="M3 10h18v4H3zM5 14v7h14v-7M12 10v11"/><path d="M12 10C3 10 5 1 9 4c2 1 3 6 3 6Zm0 0c9 0 7-9 3-6-2 1-3 6-3 6Z"/>',
    Symbol.book:
        '<path d="M12 7v14m0-14c-3-3-6-3-9-3v15c3 0 6 0 9 2 3-2 6-2 9-2V4c-3 0-6 0-9 3Z"/>',
    Symbol.calendar:
        '<rect x="3" y="5" width="18" height="16" rx="2"/><path d="M7 3v4m10-4v4M3 11h18"/>',
  };
  @override
  Widget build(BuildContext context) {
    final ink = color ?? IconTheme.of(context).color ?? const Color(0xFF203C31);
    return SvgPicture.string(
      '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round">${paths[symbol]}</svg>',
      width: size,
      height: size,
      colorFilter: ColorFilter.mode(ink, BlendMode.srcIn),
      excludeFromSemantics: true,
    );
  }
}
