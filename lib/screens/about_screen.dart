import 'package:flutter/material.dart';
import '../core/theme.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.adminBlack, Color(0xFF2A2A2A)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(24),
                boxShadow: const [
                  BoxShadow(blurRadius: 20, color: Colors.black38)
                ],
              ),
              child: Column(children: [
                const Icon(Icons.school,
                    size: 72, color: AppColors.adminGold),
                const SizedBox(height: 12),
                const Text('منصة التقارير الذكية',
                    style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: AppColors.adminGold)),
                const SizedBox(height: 4),
                const Text('نظام إدارة الحضور والغياب المدرسي',
                    style: TextStyle(color: Colors.white70)),
                const SizedBox(height: 24),
                const Divider(color: AppColors.adminGold),
                const SizedBox(height: 16),
                const Text('مطور التطبيق',
                    style: TextStyle(color: Colors.white54, fontSize: 13)),
                const SizedBox(height: 4),
                const Text('علي باناعمه',
                    style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.white)),
                const SizedBox(height: 16),
                const Text('الإصدار 1.0.0',
                    style: TextStyle(color: Colors.white38, fontSize: 12)),
              ]),
            ),
          ],
        ),
      ),
    );
  }
}
