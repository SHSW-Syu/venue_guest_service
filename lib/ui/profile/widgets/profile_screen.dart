import 'package:material_ui/material_ui.dart';

import 'package:venue_guest_service/data/repositories/venue_repository.dart';
import 'package:venue_guest_service/domain/models/customer_profile.dart';
import 'package:venue_guest_service/domain/models/membership_tier.dart';
import 'package:venue_guest_service/ui/core/theme/app_colors.dart';
import 'package:venue_guest_service/ui/core/theme/app_styles.dart';
import 'package:venue_guest_service/ui/profile/view_models/profile_view_model.dart';

import 'note/note_managed_section.dart';
import 'header/header_customer_bar.dart';
import 'header/header_section_jump_bar.dart';
import 'info/info_attendance_section.dart';
import 'info/info_basic_section.dart';
import 'service/service_utilization_section.dart';

/// 顧客詳細プロフィール画面骨格（固定ヘッダー・セクションジャンプバー・5セクション統合）
class ProfileScreen extends StatefulWidget {
  final String seatId;
  final VenueRepository repository;

  const ProfileScreen({
    super.key,
    required this.seatId,
    required this.repository,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final ProfileViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel = ProfileViewModel(
      seatId: widget.seatId,
      repository: widget.repository,
    );
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([widget.repository, _viewModel]),
      builder: (context, _) {
        final CustomerProfile customer = widget.repository.getCustomer(
          widget.seatId,
        );
        final MembershipTier tier = MembershipTier.fromSeatId(widget.seatId);
        final Color themeColor = tier.themeColor;

        return Scaffold(
          backgroundColor: AppColors.surfaceBg,
          appBar: AppBar(
            backgroundColor: AppColors.cardBg,
            foregroundColor: AppColors.primaryDark,
            elevation: 0,
            scrolledUnderElevation: 0,
            title: const Text('顧客詳細プロフィール', style: AppStyles.sectionTitle),
            titleSpacing: 0,
          ),
          body: Column(
            children: [
              HeaderCustomerBar(
                customer: customer,
                tier: tier,
                onUpdateCheckIn:
                    ({required bool isCheckedIn, String? customTime}) =>
                        widget.repository.updateCheckInStatus(
                          widget.seatId,
                          isCheckedIn: isCheckedIn,
                          customTime: customTime,
                        ),
              ),
              HeaderSectionJumpBar(
                activeIndex: _viewModel.activeSectionIndex,
                themeColor: themeColor,
                onSelectSection: _viewModel.scrollToSection,
              ),
              Expanded(
                key: _viewModel.viewportKey,
                child: _buildScrollableSections(
                  customer: customer,
                  tier: tier,
                  themeColor: themeColor,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildScrollableSections({
    required CustomerProfile customer,
    required MembershipTier tier,
    required Color themeColor,
  }) {
    return LayoutBuilder(
      builder: (context, viewportConstraints) {
        final double bottomTrailingSpace = _viewModel
            .resolveBottomTrailingSpace(
              viewportWidth: viewportConstraints.maxWidth,
              viewportHeight: viewportConstraints.maxHeight,
              historyCount: customer.attendanceHistory.length,
            );

        return SingleChildScrollView(
          controller: _viewModel.scrollController,
          padding: EdgeInsets.fromLTRB(
            24,
            ProfileViewModel.topContentPadding,
            24,
            bottomTrailingSpace,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSectionCard(
                key: _viewModel.sectionKeys[0],
                title: '基本情報',
                icon: Icons.badge_outlined,
                themeColor: themeColor,
                child: InfoBasicSection(customer: customer, tier: tier),
              ),
              const SizedBox(height: 20),
              _buildSectionCard(
                key: _viewModel.sectionKeys[1],
                title: 'サービス利用状況',
                icon: Icons.room_service_outlined,
                themeColor: themeColor,
                child: ServiceUtilizationSection(
                  customer: customer,
                  tier: tier,
                  themeColor: themeColor,
                  inventory: widget.repository.inventory,
                  getServiceLimit: widget.repository.getServiceLimit,
                  onAddService: (key) => widget.repository
                      .distributeSpecificService(widget.seatId, key),
                  onAddOverrideService: (key) => widget.repository
                      .distributeOverrideService(widget.seatId, key),
                  onRevokeRecord: (id) => widget.repository
                      .revokeServiceRecord(widget.seatId, id),
                ),
              ),
              const SizedBox(height: 20),
              _buildSectionCard(
                key: _viewModel.sectionKeys[2],
                title: '特別要望',
                icon: Icons.sticky_note_2_outlined,
                themeColor: themeColor,
                subtitle: '提供サービスごとの個別対応・配慮事項の記録',
                child: NoteManagedSection(
                  controller: _viewModel.reqNoteController,
                  sectionLabel: '特別要望',
                  hasServiceSelector: true,
                  inventoryMap: widget.repository.inventory,
                  addButtonLabel: '特別要望を追加',
                  inputHint: '対象サービスに関する個別のご要望を入力してください（例：低糖質対応を希望）...',
                  accentColor: themeColor,
                  badgeIcon: Icons.sticky_note_2_rounded,
                ),
              ),
              const SizedBox(height: 20),
              _buildSectionCard(
                key: _viewModel.sectionKeys[3],
                title: 'フィードバック',
                icon: Icons.sms_outlined,
                themeColor: themeColor,
                subtitle: '会場環境や接遇全般に関するご意見・応対メモの記録',
                child: NoteManagedSection(
                  controller: _viewModel.fbNoteController,
                  sectionLabel: 'フィードバック',
                  hasServiceSelector: false,
                  inventoryMap: widget.repository.inventory,
                  addButtonLabel: 'フィードバックを追加',
                  inputHint: '会場でのご意見・ご感想・応対メモを入力してください...',
                  accentColor: themeColor,
                  badgeIcon: Icons.sms_rounded,
                ),
              ),
              const SizedBox(height: 20),
              _buildSectionCard(
                key: _viewModel.sectionKeys[4],
                title: '参加履歴',
                icon: Icons.history_edu_outlined,
                themeColor: themeColor,
                subtitle: '過去のイベント・会場へのご来場履歴（閲覧専用）',
                child: InfoAttendanceSection(
                  history: customer.attendanceHistory,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSectionCard({
    required Key key,
    required String title,
    required IconData icon,
    required Color themeColor,
    String? subtitle,
    required Widget child,
  }) {
    return Container(
      key: key,
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: AppStyles.sectionCardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: themeColor, size: 26),
              const SizedBox(width: 9),
              Text(title, style: AppStyles.sectionTitle),
            ],
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 6),
            Text(
              subtitle,
              style: const TextStyle(
                fontSize: AppStyles.fontCaption,
                color: AppColors.slatePrimary,
              ),
            ),
          ],
          const Divider(height: 24, color: AppColors.borderLight),
          child,
        ],
      ),
    );
  }
}