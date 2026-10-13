// CLIENT BOTTOM NAV SHELL — Responsive & Safe Layout

import 'package:flutter/material.dart';

import 'client_dashboard_screen.dart';
import 'client_chat_screen.dart';
import 'client_media_screen.dart';
import 'client_profile_screen.dart';

import '../../theme/app_colors.dart';

class ClientNavigation extends StatefulWidget {
  const ClientNavigation({super.key});

  @override
  State<ClientNavigation> createState() => _ClientNavigationState();
}

class _ClientNavigationState extends State<ClientNavigation> {
  int currentIndex = 0;

  final List<Widget> screens = const [
    ClientDashboardScreen(),
    ClientMediaScreen(),
    ClientChatScreen(),
    ClientProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldDeep,

      // Keep content within the visible screen area.
      body: SafeArea(
        bottom: false,
        child: IndexedStack(
          index: currentIndex,
          children: screens,
        ),
      ),

      // Bottom navigation stays above Android system navigation.
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.scaffoldDeep,
            border: Border(
              top: BorderSide(
                color: AppColors.glassBorder,
                width: 0.7,
              ),
            ),
          ),
          child: BottomNavigationBar(
            currentIndex: currentIndex,

            onTap: (index) {
              setState(() {
                currentIndex = index;
              });
            },

            backgroundColor: AppColors.scaffoldDeep,
            selectedItemColor: AppColors.primary,
            unselectedItemColor: Colors.white54,

            type: BottomNavigationBarType.fixed,
            showUnselectedLabels: true,

            selectedFontSize: 12,
            unselectedFontSize: 11,

            elevation: 0,

            items: const [
              BottomNavigationBarItem(
                icon: Icon(Icons.dashboard_rounded),
                label: 'Dashboard',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.folder_rounded),
                label: 'Media',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.chat_bubble_rounded),
                label: 'Chat',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.person_rounded),
                label: 'Profile',
              ),
            ],
          ),
        ),
      ),
    );
  }
}