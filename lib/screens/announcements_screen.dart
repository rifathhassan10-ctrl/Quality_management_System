import 'package:flutter/material.dart';

import '../config/app_theme.dart';
import '../widgets/animated_app_background.dart';
import '../widgets/motion_widgets.dart';

/// QMS Announcements feed inspired by Reference #10.
class AnnouncementsScreen extends StatefulWidget {
  const AnnouncementsScreen({super.key});

  @override
  State<AnnouncementsScreen> createState() => _AnnouncementsScreenState();
}

class _AnnouncementsScreenState extends State<AnnouncementsScreen> {
  final Set<int> _likedIndices = {0};
  final Set<int> _expandedIndices = {};
  bool _pinnedExpanded = false;
  bool _attachmentsVisible = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _attachmentsVisible = true);
    });
  }

  static const _items = [
    (
      author: 'Poovendran Hari',
      role: 'Administration',
      time: 'Today, 09:00 AM',
      title: 'SOP & IIR Calibration Compliance Update',
      body:
          'All Intermediate QC and Final QC inspections must record calibrated Test Rig IDs and scan unit barcodes before submission.',
      likes: 12,
      pinned: true,
    ),
    (
      author: 'Quality Assurance Team',
      role: 'QC Manager',
      time: 'Yesterday, 04:30 PM',
      title: 'Weekly NCR & CAPA Review',
      body:
          'Please ensure all open NCRs requiring CAPA have root-cause notes and disposition paths updated ahead of Friday sign-off.',
      likes: 8,
      pinned: false,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return AnimatedAppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: AppTheme.navyPrimary,
          foregroundColor: Colors.white,
          title: const Text(
            'Announcements',
            style: TextStyle(color: Colors.white),
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => setState(() => _pinnedExpanded = !_pinnedExpanded),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFE0F2FE),
                  borderRadius: BorderRadius.circular(12),
                  border: const Border(
                    left: BorderSide(color: AppTheme.tealAccent, width: 4),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Expanded(
                          child: Text(
                            'Pinned announcement',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF0369A1),
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        AnimatedRotation(
                          turns: _pinnedExpanded ? 0.5 : 0.0,
                          duration: AppMotion.resolve(context, AppMotion.fast),
                          child: const Icon(
                            Icons.expand_more,
                            size: 18,
                            color: Color(0xFF0369A1),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'SOP & IIR calibration compliance guidelines are active for all shop-floor inspectors.',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    AnimatedSize(
                      duration: AppMotion.resolve(context, AppMotion.fast),
                      curve: Curves.easeOutCubic,
                      child: _pinnedExpanded
                          ? const Padding(
                              padding: EdgeInsets.only(top: 8),
                              child: Text(
                                'Verify calibration stickers before logging measurements and attach unit serial scans for all Device Inspection tasks.',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            for (int i = 0; i < _items.length; i++)
              Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: AppTheme.navyPrimary,
                            foregroundColor: Colors.white,
                            child: Text(_items[i].author[0]),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _items[i].author,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14.5,
                                  ),
                                ),
                                Text(
                                  '${_items[i].role} · ${_items[i].time}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _items[i].title,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15.5,
                        ),
                      ),
                      const SizedBox(height: 6),
                      AnimatedSize(
                        duration: AppMotion.resolve(context, AppMotion.fast),
                        curve: Curves.easeOutCubic,
                        child: Text(
                          _items[i].body,
                          maxLines: _expandedIndices.contains(i) ? null : 2,
                          overflow: _expandedIndices.contains(i)
                              ? TextOverflow.visible
                              : TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13.5,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton(
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 2),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          onPressed: () {
                            setState(() {
                              if (_expandedIndices.contains(i)) {
                                _expandedIndices.remove(i);
                              } else {
                                _expandedIndices.add(i);
                              }
                            });
                          },
                          child: Text(
                            _expandedIndices.contains(i)
                                ? 'Show less'
                                : 'Read more',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      if (_items[i].pinned) ...[
                        const SizedBox(height: 8),
                        SizedBox(
                          height: 44,
                          child: AnimatedOpacity(
                            opacity: _attachmentsVisible ? 1.0 : 0.0,
                            duration: AppMotion.resolve(
                              context,
                              AppMotion.normal,
                            ),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF8FAFC),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: AppTheme.borderLight,
                                ),
                              ),
                              child: const Row(
                                children: [
                                  Icon(
                                    Icons.description_outlined,
                                    size: 18,
                                    color: AppTheme.indigoAccent,
                                  ),
                                  SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'SOP-QMS-2026-Calibration-Checklist.pdf',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                      const Divider(height: 22),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: TextButton.icon(
                              onPressed: () {
                                setState(() {
                                  if (_likedIndices.contains(i)) {
                                    _likedIndices.remove(i);
                                  } else {
                                    _likedIndices.add(i);
                                  }
                                });
                              },
                              icon: Icon(
                                _likedIndices.contains(i)
                                    ? Icons.thumb_up
                                    : Icons.thumb_up_outlined,
                                size: 18,
                                color: AppTheme.indigoAccent,
                              ),
                              label: Text(
                                'Acknowledge (${_items[i].likes + (_likedIndices.contains(i) ? 1 : 0)})',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Text(
                            'QMS Notice',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppTheme.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
