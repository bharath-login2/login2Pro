// ignore_for_file: must_be_immutable

import 'dart:developer';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:login2/core/common.dart';
import 'package:login2/models/expense/expense_post.dart';
import 'package:login2/screens/leadManagement/callHistoryPage.dart';
import 'package:login2/service/service.dart';
import '../../screens/homePage.dart';
import 'callLogs/callLogs.dart';
import 'officialWhatsapp/chat_home_screen.dart';

class BottomNavigation extends StatefulWidget {
  String token;
  String phoneCallLogPermission;
  String? name;
  String? userId;
  GlobalKey<ScaffoldState>? scaffoldKey;
  bool showMenuIcon;

  BottomNavigation(
    this.token, {
    required this.phoneCallLogPermission,
    this.name,
    this.userId,
    this.scaffoldKey,
    this.showMenuIcon = true,
    super.key,
  });

  @override
  _BottomNavigationState createState() => _BottomNavigationState();
}

class _BottomNavigationState extends State<BottomNavigation> {
  static const Color _barColor = Color(0xFF406dbe);

  String whatsappPermissions = "";
  String workWithoutLogin = "";
  bool uploadCallLog = false;
  String viewStaff = "";
  String startAndStopWorkPermission = "";
  CommonResponse? loginOrNot;

  bool get _canShowWhatsApp =>
      whatsappPermissions.trim().toLowerCase() == 'true';

  /// Show Call Log & WhatsApp in the bottom bar ONLY when both permissions
  /// are enabled so the bar always stays visually symmetric around the FAB.
  bool get _showCallLogAndWhatsApp => uploadCallLog && _canShowWhatsApp;

  @override
  void initState() {
    super.initState();
    getPermissions();
    check();
  }

  Future<void> getPermissions() async {
    try {
      final workWithoutLoginPref =
          await Common.getSharedPref("workWithoutLogin");
      final whatsappPref = await Common.getSharedPref("officialWhatsApp");
      final viewStaffPref = await Common.getSharedPref("viewStaffPermission");
      final uploadCallLogPref = await Common.getSharedPref("uploadCallLog");
      final startStopPref =
          await Common.getSharedPref("startAndStopWorkPermission");

      bool parsedCallLog = false;
      if (uploadCallLogPref is bool) {
        parsedCallLog = uploadCallLogPref;
      } else if (uploadCallLogPref is String) {
        parsedCallLog = uploadCallLogPref.trim().toLowerCase() == "true";
      }

      if (!mounted) return;
      setState(() {
        workWithoutLogin = (workWithoutLoginPref ?? '').toString();
        whatsappPermissions = (whatsappPref ?? '').toString();
        viewStaff = (viewStaffPref ?? '').toString();
        uploadCallLog = parsedCallLog;
        startAndStopWorkPermission = (startStopPref ?? '').toString();
      });
      log(whatsappPermissions);
    } catch (e) {
      log(e.toString());
    }
  }

  Future<void> check() async {
    try {
      loginOrNot = await HttpService.getLoginorNot(widget.token);
    } catch (e) {
      log(e.toString());
    }
  }

  void _onHomeTap() {
    if (!mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => HomePage(widget.token),
      ),
    );
  }

  Future<void> _onCallLogTap() async {
    if (!uploadCallLog) {
      _dialogue(context, 'Call Log');
      return;
    }
    if (startAndStopWorkPermission == "true" && workWithoutLogin != "true") {
      _dialoguelogin(context, 'Please login to continue');
      return;
    }

    if (Platform.isAndroid) {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => CallLogs(
            widget.token,
            widget.name,
            widget.userId,
          ),
        ),
      );
    } else if (Platform.isIOS) {
      final accessCallRecordingPermission =
          await Common.getSharedPref("accessCallRecordingPermission");
      final userId = await Common.getSharedPref("userId");
      final name = await Common.getSharedPref("name");
      if (!mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => CallHistoryPage(
            widget.token,
            name,
            userId,
            accessCallRecordingPermission == "true",
          ),
        ),
      );
    }
  }

  void _onWhatsAppTap() {
    if (!_canShowWhatsApp) {
      _dialogue(context, 'WhatsApp');
      return;
    }
    if (startAndStopWorkPermission == "true" && workWithoutLogin != "true") {
      _dialoguelogin(context, 'Please login to continue');
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const ChatHomeScreen(),
      ),
    );
  }

  void _onMenuTap() {
    if (widget.scaffoldKey != null &&
        widget.scaffoldKey!.currentState != null) {
      widget.scaffoldKey!.currentState!.openEndDrawer();
    } else {
      try {
        Scaffold.of(context).openEndDrawer();
      } catch (e) {
        debugPrint("Error opening end drawer: $e");
      }
    }
  }

  Widget _buildNavItem({
    required String tooltip,
    required VoidCallback onTap,
    IconData? icon,
    double iconSize = 24,
    Widget? customIcon,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(24),
          splashColor: Colors.white.withOpacity(0.18),
          highlightColor: Colors.white.withOpacity(0.08),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: customIcon ??
                Icon(
                  icon,
                  size: iconSize,
                  color: Colors.white,
                ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool showBoth = _showCallLogAndWhatsApp;

    return BottomAppBar(
      height: 55,
      padding: EdgeInsets.zero,
      color: _barColor,
      notchMargin: 6,
      shape: const AutomaticNotchedShape(
        RoundedRectangleBorder(
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(15),
            topRight: Radius.circular(15),
          ),
        ),
        RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(15)),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Row(
              mainAxisAlignment: showBoth
                  ? MainAxisAlignment.spaceEvenly
                  : MainAxisAlignment.center,
              children: [
                _buildNavItem(
                  tooltip: 'Home',
                  icon: Icons.home,
                  iconSize: 24,
                  onTap: _onHomeTap,
                ),
                if (showBoth)
                  _buildNavItem(
                    tooltip: 'Call Log',
                    icon: Icons.call,
                    iconSize: 23,
                    onTap: _onCallLogTap,
                  ),
              ],
            ),
          ),
          const SizedBox(width: 72),
          Expanded(
            child: Row(
              mainAxisAlignment: showBoth
                  ? MainAxisAlignment.spaceEvenly
                  : MainAxisAlignment.center,
              children: [
                if (showBoth)
                  _buildNavItem(
                    tooltip: 'WhatsApp',
                    onTap: _onWhatsAppTap,
                    customIcon: Image.asset(
                      "assets/main/whatsappIcon.png",
                      width: 22,
                      height: 22,
                    ),
                  ),
                _buildNavItem(
                  tooltip: 'Menu',
                  icon: Icons.menu,
                  iconSize: 24,
                  onTap: _onMenuTap,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

void _dialogue(BuildContext context, title) {
  showDialog(
    context: context,
    builder: (BuildContext ctx) {
      return AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: const Text('Alert !!!'),
        content: const Text(
          'You have no permission to access the feature please contact the support team',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
            },
            child: const Text('Close'),
          ),
        ],
      );
    },
  );
}

void _dialoguelogin(BuildContext context, title) {
  showDialog(
    context: context,
    builder: (BuildContext ctx) {
      return AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: const Text('Alert !!!'),
        content: const Text('Please Login To Make Any Changes In The App'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
            },
            child: const Text('Close'),
          ),
        ],
      );
    },
  );
}
