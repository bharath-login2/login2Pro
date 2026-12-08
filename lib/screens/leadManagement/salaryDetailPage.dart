// import 'package:flutter/material.dart';
// import 'package:lucide_icons/lucide_icons.dart';
// import 'package:login2/models/lead_management/salaryDetailsModel.dart';
// import 'package:login2/service/service.dart';

// class SalaryDetailPage extends StatelessWidget {
//   final String staffName;
//   final String Id;

//   const SalaryDetailPage({
//     super.key,
//     required this.staffName,
//     required this.Id,
//   });

//   Future<SalaryDetailsModel?> fetchDetails() {
//     return HttpService.getSalaryDetails(Id);
//   }

//   Widget buildSectionCard(String title, IconData icon,
//       List<Map<String, String>> items, Color color) {
//     return Card(
//       elevation: 4,
//       margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
//       shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
//       child: Padding(
//         padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             Row(
//               children: [
//                 CircleAvatar(
//                   radius: 18,
//                   backgroundColor: color.withOpacity(0.1),
//                   child: Icon(icon, color: color, size: 20),
//                 ),
//                 const SizedBox(width: 10),
//                 Text(
//                   title,
//                   style: TextStyle(
//                     fontSize: 16,
//                     color: color,
//                     fontWeight: FontWeight.w600,
//                   ),
//                 ),
//               ],
//             ),
//             const SizedBox(height: 12),
//             ...items.map((item) => Padding(
//                   padding: const EdgeInsets.symmetric(vertical: 6),
//                   child: Row(
//                     mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                     children: [
//                       Text(item['label']!,
//                           style: const TextStyle(fontWeight: FontWeight.w500)),
//                       Text(item['value']!,
//                           style: const TextStyle(fontWeight: FontWeight.bold)),
//                     ],
//                   ),
//                 )),
//           ],
//         ),
//       ),
//     );
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(
//         title: Text(staffName, style: const TextStyle(color: Colors.white)),
//         backgroundColor: Colors.blue,
//         iconTheme: const IconThemeData(color: Colors.white),
//       ),
//       body: FutureBuilder<SalaryDetailsModel?>(
//         future: fetchDetails(),
//         builder: (context, snapshot) {
//           if (snapshot.connectionState == ConnectionState.waiting) {
//             return const Center(child: CircularProgressIndicator());
//           }
//           if (!snapshot.hasData || snapshot.data == null) {
//             debugPrint("❌ Snapshot error: ${snapshot.error}");
//             debugPrint("❌ Snapshot data: ${snapshot.data}");
//             return const Center(child: Text("Failed to load salary details"));
//           }

//           final data = snapshot.data!.data;
//           final working = data.workingDetails;
//           final leave = data.leaveDetails;
//           final salary = data.salaryDetails;

//           return SingleChildScrollView(
//             child: Column(
//               children: [
//                 const SizedBox(height: 12),
//                 buildSectionCard(
//                     "Working Details",
//                     LucideIcons.briefcase,
//                     [
//                       {
//                         "label": "Total Working Days",
//                         "value": working.totalWorkingDays.toString()
//                       },
//                       {
//                         "label": "Full Day",
//                         "value": working.fullDays.toString()
//                       },
//                       {
//                         "label": "Half Day",
//                         "value": working.halfDays.toString()
//                       },
//                       {
//                         "label": "Total Worked Days",
//                         "value": working.totalWorkedDays.toStringAsFixed(2)
//                       },
//                     ],
//                     Colors.indigo),
//                 buildSectionCard(
//                     "Leave Details",
//                     LucideIcons.calendarX,
//                     [
//                       {
//                         "label": "Available Leave",
//                         "value": leave.availableLeave.toString()
//                       },
//                       {
//                         "label": "Casual Leave",
//                         "value": leave.casualLeave.toString()
//                       },
//                       {
//                         "label": "Saturday Leave",
//                         "value": leave.saturdayLeave.toString()
//                       },
//                       {
//                         "label": "Total Leave",
//                         "value": leave.totalLeave.toStringAsFixed(2)
//                       },
//                       {"label": "LOP", "value": leave.lop.toStringAsFixed(2)},
//                     ],
//                     Colors.orange),
//                 buildSectionCard(
//                     "Salary Details",
//                     LucideIcons.wallet,
//                     [
//                       {
//                         "label": "Salary Credit Days",
//                         "value": salary.salaryCreditDays.toStringAsFixed(2)
//                       },
//                       {
//                         "label": "Monthly Salary",
//                         "value": "₹${salary.monthlySalary}"
//                       },
//                       {"label": "Per Day", "value": "₹${salary.perDaySalary}"},
//                       {
//                         "label": "Incentives/Addons",
//                         "value": "₹${salary.incentives}"
//                       },
//                       {"label": "Deductions", "value": "₹${salary.deductions}"},
//                       {
//                         "label": "Total Salary",
//                         "value": "₹${salary.netSalary}"
//                       },
//                     ],
//                     Colors.purple),

//                 // Remarks Container below Salary Details
//                 Builder(builder: (context) {
//                   final remarksText = (data.remarks != null &&
//                           data.remarks!.trim().isNotEmpty &&
//                           data.remarks != "null")
//                       ? data.remarks!
//                       : ((salary.remarks != null &&
//                               salary.remarks!.trim().isNotEmpty &&
//                               salary.remarks != "null")
//                           ? salary.remarks!
//                           : null);

//                   if (remarksText == null) return const SizedBox.shrink();

//                   return Card(
//                     elevation: 4,
//                     margin: const EdgeInsets.symmetric(
//                         horizontal: 16, vertical: 10),
//                     shape: RoundedRectangleBorder(
//                         borderRadius: BorderRadius.circular(12)),
//                     child: Padding(
//                       padding: const EdgeInsets.symmetric(
//                           horizontal: 16, vertical: 18),
//                       child: Column(
//                         crossAxisAlignment: CrossAxisAlignment.start,
//                         children: [
//                           Row(
//                             children: [
//                               CircleAvatar(
//                                 radius: 18,
//                                 backgroundColor: Colors.teal.withOpacity(0.1),
//                                 child: const Icon(LucideIcons.messageSquare,
//                                     color: Colors.teal, size: 20),
//                               ),
//                               const SizedBox(width: 10),
//                               const Text(
//                                 "Remarks",
//                                 style: TextStyle(
//                                   fontSize: 16,
//                                   color: Colors.teal,
//                                   fontWeight: FontWeight.w600,
//                                 ),
//                               ),
//                             ],
//                           ),
//                           const SizedBox(height: 12),
//                           Container(
//                             width: double.infinity,
//                             padding: const EdgeInsets.all(12),
//                             decoration: BoxDecoration(
//                               color: Colors.teal.shade50.withOpacity(0.5),
//                               borderRadius: BorderRadius.circular(8),
//                               border: Border.all(
//                                   color: Colors.teal.shade200, width: 1),
//                             ),
//                             child: Text(
//                               remarksText,
//                               style: TextStyle(
//                                 fontSize: 14,
//                                 color: Colors.grey.shade800,
//                                 fontWeight: FontWeight.w500,
//                               ),
//                             ),
//                           ),
//                         ],
//                       ),
//                     ),
//                   );
//                 }),
//                 const SizedBox(height: 20),
//               ],
//             ),
//           );
//         },
//       ),
//     );
//   }
// }

///above is old code
import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:shimmer/shimmer.dart';
import 'package:login2/core/app_colors.dart';
import 'package:login2/models/lead_management/salaryDetailsModel.dart';
import 'package:login2/service/service.dart';

/// Same screen, same data, same API call (HttpService.getSalaryDetails(Id)).
/// Only the UI is redesigned. The request is now made once (not on every
/// rebuild) and the page supports pull-to-refresh and a Retry button.
class SalaryDetailPage extends StatefulWidget {
  final String staffName;
  final String Id;

  const SalaryDetailPage({
    super.key,
    required this.staffName,
    required this.Id,
  });

  @override
  State<SalaryDetailPage> createState() => _SalaryDetailPageState();
}

class _SalaryDetailPageState extends State<SalaryDetailPage> {
  static const Color _teal = Color(0xFF0D9488);

  late Future<SalaryDetailsModel?> _future;

  @override
  void initState() {
    super.initState();
    _future = fetchDetails();
  }

  Future<SalaryDetailsModel?> fetchDetails() {
    return HttpService.getSalaryDetails(widget.Id);
  }

  void _reload() {
    setState(() {
      _future = fetchDetails();
    });
  }

  // ------------------------------------------------------------------ build
  @override
  Widget build(BuildContext context) {
    final String name = widget.staffName;

    return Scaffold(
      backgroundColor: AppColors.pageBackground,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        flexibleSpace: Container(
          decoration: const BoxDecoration(gradient: AppColors.appBarGradient),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              "Salary Details",
              style: TextStyle(
                color: Colors.white.withOpacity(0.85),
                fontSize: 12.5,
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
      body: FutureBuilder<SalaryDetailsModel?>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return _buildSkeleton();
          }
          if (!snapshot.hasData || snapshot.data == null) {
            debugPrint("❌ Snapshot error: ${snapshot.error}");
            debugPrint("❌ Snapshot data: ${snapshot.data}");
            return _buildError();
          }

          final data = snapshot.data!.data;
          final working = data.workingDetails;
          final leave = data.leaveDetails;
          final salary = data.salaryDetails;

          // remarks logic unchanged
          final remarksText = (data.remarks != null &&
                  data.remarks!.trim().isNotEmpty &&
                  data.remarks != "null")
              ? data.remarks!
              : ((salary.remarks != null &&
                      salary.remarks!.trim().isNotEmpty &&
                      salary.remarks != "null")
                  ? salary.remarks!
                  : null);

          return RefreshIndicator(
            color: AppColors.primary,
            onRefresh: () async {
              _reload();
              try {
                await _future;
              } catch (_) {}
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
              child: Column(
                children: [
                  // ---------- hero summary
                  _buildHeroCard(
                    name: name,
                    netSalary: "₹${salary.netSalary}",
                    workedDays: working.totalWorkedDays.toStringAsFixed(2),
                    creditDays: salary.salaryCreditDays.toStringAsFixed(2),
                    leaveDays: leave.totalLeave.toStringAsFixed(2),
                  ),
                  const SizedBox(height: 16),

                  // ---------- working
                  _buildSectionCard(
                    title: "Working Details",
                    icon: LucideIcons.briefcase,
                    color: AppColors.accent,
                    items: [
                      _Item("Total Working Days",
                          working.totalWorkingDays.toString()),
                      _Item("Full Day", working.fullDays.toString()),
                      _Item("Half Day", working.halfDays.toString()),
                      _Item("Total Worked Days",
                          working.totalWorkedDays.toStringAsFixed(2),
                          highlight: true),
                    ],
                  ),

                  // ---------- leave
                  _buildSectionCard(
                    title: "Leave Details",
                    icon: LucideIcons.calendarX,
                    color: AppColors.leave,
                    items: [
                      _Item("Available Leave", leave.availableLeave.toString()),
                      _Item("Casual Leave", leave.casualLeave.toString()),
                      _Item("Saturday Leave", leave.saturdayLeave.toString()),
                      _Item("Total Leave", leave.totalLeave.toStringAsFixed(2),
                          highlight: true),
                      _Item("LOP", leave.lop.toStringAsFixed(2),
                          valueColor: AppColors.danger),
                    ],
                  ),

                  // ---------- salary
                  _buildSectionCard(
                    title: "Salary Details",
                    icon: LucideIcons.wallet,
                    color: AppColors.todo,
                    items: [
                      _Item("Salary Credit Days",
                          salary.salaryCreditDays.toStringAsFixed(2)),
                      _Item("Monthly Salary", "₹${salary.monthlySalary}"),
                      _Item("Per Day", "₹${salary.perDaySalary}"),
                      _Item("Incentives/Addons", "₹${salary.incentives}",
                          valueColor: AppColors.success),
                      _Item("Deductions", "₹${salary.deductions}",
                          valueColor: AppColors.danger),
                      _Item("Total Salary", "₹${salary.netSalary}",
                          highlight: true),
                    ],
                  ),

                  // ---------- remarks
                  if (remarksText != null) _buildRemarksCard(remarksText),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ------------------------------------------------------------- hero card
  Widget _buildHeroCard({
    required String name,
    required String netSalary,
    required String workedDays,
    required String creditDays,
    required String leaveDays,
  }) {
    final String initial = name.isNotEmpty ? name[0].toUpperCase() : '?';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.30),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.22),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  initial,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      "Salary summary",
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.8),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            "Total Salary",
            style: TextStyle(
              color: Colors.white.withOpacity(0.85),
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            netSalary,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 32,
              height: 1.15,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.14),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Expanded(child: _heroStat("Worked Days", workedDays)),
                _heroDivider(),
                Expanded(child: _heroStat("Credit Days", creditDays)),
                _heroDivider(),
                Expanded(child: _heroStat("Leave", leaveDays)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _heroStat(String label, String value) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withOpacity(0.8),
            fontSize: 11.5,
          ),
        ),
      ],
    );
  }

  Widget _heroDivider() {
    return Container(
      width: 1,
      height: 28,
      color: Colors.white.withOpacity(0.25),
    );
  }

  // ---------------------------------------------------------- section card
  Widget _buildSectionCard({
    required String title,
    required IconData icon,
    required Color color,
    required List<_Item> items,
  }) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 18),
              ),
              const SizedBox(width: 10),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // rows
          for (int i = 0; i < items.length; i++) ...[
            _buildRow(items[i], color),
            if (i != items.length - 1 &&
                !items[i].highlight &&
                !items[i + 1].highlight)
              const Divider(height: 1, color: AppColors.divider),
          ],
          const SizedBox(height: 6),
        ],
      ),
    );
  }

  Widget _buildRow(_Item item, Color accent) {
    if (item.highlight) {
      // key row of the card (total) gets a tinted background
      return Container(
        margin: const EdgeInsets.symmetric(vertical: 6),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        decoration: BoxDecoration(
          color: accent.withOpacity(0.09),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                item.label,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textDark,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              item.value,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: item.valueColor ?? accent,
              ),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              item.label,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w500,
                color: AppColors.textGrey,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            item.value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: item.valueColor ?? AppColors.textDark,
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------- remarks card
  Widget _buildRemarksCard(String remarksText) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: _teal.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(LucideIcons.messageSquare,
                    color: _teal, size: 18),
              ),
              const SizedBox(width: 10),
              const Text(
                "Remarks",
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _teal.withOpacity(0.07),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _teal.withOpacity(0.25)),
            ),
            child: Text(
              remarksText,
              style: const TextStyle(
                fontSize: 13.5,
                height: 1.4,
                color: AppColors.textMedium,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------- loading / error UI
  Widget _buildSkeleton() {
    Widget box(double h) => Container(
          height: h,
          margin: const EdgeInsets.only(bottom: 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
          ),
        );

    return Shimmer.fromColors(
      baseColor: AppColors.skeletonBase,
      highlightColor: AppColors.skeletonHighlight,
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
        child: Column(
          children: [box(190), box(200), box(230), box(260)],
        ),
      ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                color: AppColors.danger.withOpacity(0.10),
                shape: BoxShape.circle,
              ),
              child: Icon(LucideIcons.wallet,
                  size: 32, color: AppColors.danger.withOpacity(0.8)),
            ),
            const SizedBox(height: 14),
            const Text(
              "Failed to load salary details",
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              "Check your connection and try again.",
              style: TextStyle(fontSize: 12.5, color: AppColors.textGrey),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _reload,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text("Retry"),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                elevation: 0,
                padding:
                    const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One row inside a section card.
class _Item {
  final String label;
  final String value;
  final Color? valueColor; // e.g. red for deductions
  final bool highlight; // true = tinted "total" row

  const _Item(this.label, this.value,
      {this.valueColor, this.highlight = false});
}
