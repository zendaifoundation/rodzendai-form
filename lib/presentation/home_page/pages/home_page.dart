import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:rodzendai_form/core/constants/app_colors.dart';
import 'package:rodzendai_form/core/constants/app_shadow.dart';
import 'package:rodzendai_form/core/constants/app_text_styles.dart';
import 'package:rodzendai_form/core/services/auth_service.dart';
import 'package:rodzendai_form/core/services/project_policy_service.dart';
import 'package:rodzendai_form/core/utils/env_helper.dart';
import 'package:rodzendai_form/presentation/home_page/widgets/card_menu_item.dart';
import 'package:rodzendai_form/widgets/appbar_customer.dart';
import 'package:rodzendai_form/widgets/dialog/app_dialogs.dart';
import 'package:rodzendai_form/widgets/loading_widget.dart';
import 'package:rodzendai_form/widgets/version_widget.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = context.watch<AuthService>();

    // แสดง loading ขณะกำลัง initialize
    if (authService.isLoading) {
      return Scaffold(
        backgroundColor: AppColors.white,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 16,
            children: [
              LoadingWidget(),
              Text('กำลังโหลด...', style: AppTextStyles.regular),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      // appBar: AppBar(
      //   title: const Text(
      //     'บริการรถรับ-ส่งผู้ป่วย',
      //     style: TextStyle(
      //       fontSize: 20,
      //       color: AppColors.white,
      //       fontWeight: FontWeight.bold,
      //     ),
      //   ),
      //   backgroundColor: AppColors.primary,
      //   actions: [
      //     // Show user info if logged in
      //     if (authService.isAuthenticated)
      //       Padding(
      //         padding: const EdgeInsets.only(right: 16),
      //         child: Row(
      //           children: [
      //             if (authService.pictureUrl != null)
      //               LoadingWidget()
      //             else
      //               const CircleAvatar(
      //                 radius: 16,
      //                 child: Icon(Icons.person, size: 18),
      //               ),
      //             const SizedBox(width: 8),
      //             Text(
      //               authService.displayName ?? '-',
      //               style: const TextStyle(
      //                 color: AppColors.white,
      //                 fontSize: 14,
      //               ),
      //             ),
      //             // const SizedBox(width: 12),
      //             // ปุ่ม Logout
      //             // CustomPopupMenuButton(),
      //           ],
      //         ),
      //       ),
      //   ],
      // ),
      appBar: AppBarCustomer(
        title: 'บริการรถรับ-ส่งผู้ป่วย',
        showBackButton: false,
      ),
      backgroundColor: AppColors.white,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Align(
          alignment: Alignment.topCenter,
          child: Container(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Column(
              spacing: 16,
              crossAxisAlignment: CrossAxisAlignment.center,
              mainAxisAlignment: MainAxisAlignment.start,
              children: [
                _buildCardHeader(),
                CardMenuItem(
                  imagePath: 'assets/images/img_register.png',
                  title: 'ลงทะเบียนรับสิทธิ์',
                  description: 'สำหรับการลงทะเบียนรับสิทธิ์',
                  onTap: () async {
                    final open =
                        await ProjectPolicyService.isRegistrationOpen();
                    if (!context.mounted) return;
                    if (!open) {
                      await AppDialogs.warning(
                        context,
                        maxWidth: 450,
                        title: 'หมดเวลาลงทะเบียน',
                        message:
                            'หมดเวลาลงทะเบียนรับสิทธิ์แล้ว กรุณาติดตามประกาศรอบถัดไป',
                        buttonText: 'เข้าใจแล้ว',
                      );
                      return;
                    }
                    context.go('/register-to-claim-your-rights');
                  },
                ),
                CardMenuItem(
                  imagePath: 'assets/images/img_document.png',
                  title: 'จองคิวใช้บริการ',
                  description:
                      'สำหรับการจองการใช้บริการรถรับ-ส่งผู้ป่วยตามหมายนัด',
                  onTap: () async {
                    await AppDialogs.warning(
                      context,
                      maxWidth: 450,

                      // message:
                      //     '• กรุณาจองล่วงหน้าอย่างน้อย 24 ชั่วโมง\n• บริการรถพยาบาล กรุณาจองล่วงหน้าอย่างน้อย 5 วันทำการ\n• ให้บริการเฉพาะ ผู้สูงอายุ คนพิการ และผู้มีความลำบาก',
                      message: _getMessageService(),
                      title: 'ข้อควรทราบ',
                      buttonText: 'เข้าใจแล้ว',
                    );
                    context.go('/register');
                  },
                ),
                CardMenuItem(
                  imagePath: 'assets/images/img_check_status.png',
                  title: 'ตรวจสอบสถานะ',
                  description: 'ค้นหาและตรวจสอบสถานะการจองด้วยเลขบัตรประชาชน',
                  onTap: () {
                    context.go('/register-status');
                  },
                ),
                // เมนูทดสอบ OCR บัตรประชาชน — ปิดไว้ OCR ใช้งานจริงใน step 1 ของฟอร์มลงทะเบียนแล้ว
                // เข้าหน้าทดสอบได้ตรงที่ /ocr-test
                // if (EnvHelper.isDevelopment)
                //   CardMenuItem(
                //     imagePath: 'assets/images/img_document.png',
                //     title: 'TEST OCR',
                //     description:
                //         'อัปโหลดบัตรประชาชนเพื่อทดสอบการอ่านข้อมูลด้วย OCR (สำหรับทดสอบ)',
                //     onTap: () {
                //       context.go('/ocr-test');
                //     },
                //   ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Container _buildCardHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: AppShadow.primaryShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        spacing: 8,
        children: [
          Center(child: _buildLogo()),
          const Text(
            'ยินดีต้อนรับเข้าสู่ระบบ',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: AppColors.primary,
            ),
          ),
          Divider(color: AppColors.secondary.withOpacity(0.16), thickness: 1),
          const Text(
            'ลงทะเบียน รถเส้นด้าย',
            style: TextStyle(
              fontSize: 19.2,
              color: AppColors.primary,
              fontWeight: FontWeight.bold,
              height: 1.6,
            ),
          ),
          const Text(
            'บริการรถรับ-ส่งผู้ป่วยตามหมายนัด',
            style: TextStyle(
              fontSize: 17.5,
              color: AppColors.text,
              fontWeight: FontWeight.w500,
            ),
          ),
          VersionViewWidget(),
        ],
      ),
    );
  }

  Widget _buildLogo() {
    String? customerCode = EnvHelper.customerCode;
    log('bild Logo Customer Code: $customerCode');

    // Map customerCode -> partner logo asset path
    const partnerLogos = <String, String>{
      'samed': 'assets/images/img_partner_x_samed.png',
      'pattaya': 'assets/images/img_partner_x_pattaya.png',
      'tessaban_angsila': 'assets/images/img_partner_x_tessaban_angsila.png',
      'tessaban_saensuk': 'assets/images/img_partner_x_tessaban_saensuk.png',
      'kanchanaburi': 'assets/images/img_partner_x_kanchanaburi.png',
      'pathumthani': 'assets/images/img_partner_x_pathumthani.png',
      'tessaban_makhamkhu':
          'assets/images/img_partner_x_tessaban_makhamkhu.png',
      'tessaban_raikhing': 'assets/images/img_partner_x_tessaban_raikhing.png',
      'tessaban_songpeenong':
          'assets/images/img_partner_x_tessaban_songpeenong.png',
      'tessaban_sampran':
          'assets/images/img_partner_x_tessaban_sampran.png',
      'tessaban_nongtumlueng':
          'assets/images/img_partner_x_tessaban_nongtumlueng.png',
    };

    final partnerLogo = partnerLogos[customerCode];
    if (partnerLogo != null) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        spacing: 16,
        children: [
          //Image.asset('assets/images/img_logo.png', width: 150, height: 150),
          Image.asset(
            partnerLogo,
            width: 250,
            filterQuality: FilterQuality.high,
            isAntiAlias: true,
          ),
        ],
      );
    }
    // if (customerCode == 'pattaya') {
    //   return Image.asset(
    //     'assets/images/img_partner_x_pattaya.png',
    //     width: 250,
    //     height: 250,
    //     isAntiAlias: true,
    //   );
    // }
    // if (customerCode == 'tessaban_angsila') {
    //   return Image.asset(
    //     'assets/images/img_partner_x_tessaban_angsila.png',
    //     width: 250,
    //     height: 250,
    //     isAntiAlias: true,
    //   );
    // }
    // if (customerCode == 'tessaban_saensuk') {
    //   return Image.asset(
    //     'assets/images/img_partner_x_tessaban_saensuk.png',
    //     width: 250,
    //     height: 250,
    //     isAntiAlias: true,
    //   );
    // }
    return Image.asset(
      'assets/images/img_logo.png',
      width: 150,
      height: 150,
      filterQuality: FilterQuality.high,
      isAntiAlias: true,
    );
  }

  String _getMessageService() {
    String customerCode = EnvHelper.customerCode ?? '';
    if (customerCode == 'samed' || customerCode == 'pattaya') {
      return '• กรุณาจองล่วงหน้าอย่างน้อย 3 วันทำการ\n• ให้บริการเฉพาะ ผู้สูงอายุ คนพิการ และผู้มีความลำบาก';
    } else if (customerCode == 'tessaban_angsila') {
      return '🚙 รถบริการสาธารณะ จองล่วงหน้า 3 วันทำการ (24 ชม.)\n🚑 รถพยาบาล จองล่วงหน้า 7 วันทำการ\n\nให้บริการเฉพาะผู้สูงอายุ คนพิการ และผู้มีความลำบากในการเดินทาง';
    } else if (customerCode == 'kanchanaburi' ||
        customerCode == 'tessaban_makhamkhu' ||
        customerCode == 'tessaban_raikhing' ||
        customerCode == 'tessaban_songpeenong' ||
        customerCode == 'tessaban_sampran' ||
        customerCode == 'tessaban_nongtumlueng') {
      return '🚙 รถบริการสาธารณะ จองล่วงหน้า 3 วันทำการ (24 ชม.)\n🚑 รถพยาบาล จองล่วงหน้า 7 วันทำการ\n\nให้บริการเฉพาะผู้สูงอายุ คนพิการ และผู้มีความลำบากในการเดินทาง';
    } else if (customerCode == 'pathumthani') {
      return '🚙 รถบริการสาธารณะ จองล่วงหน้า 1-3 วันทำการ (24 ชม.)\n🚑 รถพยาบาล จองล่วงหน้า 7 วันทำการ\n\nให้บริการเฉพาะผู้สูงอายุ คนพิการ และผู้มีความลำบากในการเดินทาง';
    } else {
      return '🚙 รถบริการสาธารณะ จองล่วงหน้า 1 วันทำการ (24 ชม.)\n🚑 รถพยาบาล จองล่วงหน้า 5 วันทำการ\n\nให้บริการเฉพาะผู้สูงอายุ คนพิการ และผู้มีความลำบากในการเดินทาง';
    }
  }
}
