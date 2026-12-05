import 'package:flutter/material.dart';

import 'screens/account.dart';
import 'screens/admin.dart';
import 'screens/bookings.dart';
import 'screens/chat.dart';
import 'screens/detail.dart';
import 'screens/guardian.dart';
import 'screens/home.dart';
import 'screens/inquiry.dart';
import 'screens/op_inbox.dart';
import 'screens/operator.dart';
import 'screens/payment.dart';
import 'screens/request.dart';
import 'screens/popular.dart';
import 'screens/search.dart';
import 'screens/start.dart';

typedef ScreenBuilder = Widget Function();

/// 라우트 이름 → 화면. 목업의 R 객체.
final Map<String, ScreenBuilder> routes = {
  // 시작
  'splash': () => const SplashScreen(),
  'start': () => const StartScreen(),
  // 청소년
  'home': () => const HomeScreen(),
  'popular': () => const PopularScreen(),
  'search': () => const SearchScreen(),
  'results': () => const ResultsScreen(),
  'detail': () => const DetailScreen(),
  'inquiry': () => const InquiryScreen(),
  't-inq': () => const MyInquiriesScreen(),
  't-req': () => const ConsentRequestScreen(),
  't-status': () => const StatusScreen(),
  't-pay': () => const PayCheckScreen(),
  't-pin': () => const PinScreen(),
  't-done': () => const PayDoneScreen(),
  'login': () => const LoginScreen(),
  'my-bookings': () => const MyBookingsScreen(),
  'signup': () => const SignupScreen(),
  'chat': () => const ChatScreen(),
  // 보호자
  'g1': () => const GuardIntroScreen(),
  'g2': () => const GuardInfoScreen(),
  'g3': () => const GuardAgreeScreen(),
  'g4': () => const GuardAuthScreen(),
  'g5': () => const GuardDocsScreen(),
  'g6': () => const GuardDoneScreen(),
  // 운영자
  'op-home': () => const OpHomeScreen(),
  'op-stay': () => const OpStayScreen(),
  'op-add': () => const OpAddStayScreen(),
  'op-req': () => const OpRequestsScreen(),
  'op-req-d': () => const OpRequestDetailScreen(),
  'op-inq': () => const OpInboxScreen(),
  'op-inq-d': () => const OpInquiryDetailScreen(),
  // 관리자
  'ad-home': () => const AdminHomeScreen(),
  'ad-acc': () => const AdminAccountsScreen(),
  'ad-acc-new': () => const AdminNewOperatorScreen(),
  'ad-req': () => const AdminStayRequestsScreen(),
  'ad-inq': () => const OpInboxScreen(admin: true),
  'ad-inq-d': () => const OpInquiryDetailScreen(admin: true),
  // end
};
