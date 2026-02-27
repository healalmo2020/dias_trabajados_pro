import 'package:flutter/material.dart';
import 'core/constants/app_constants.dart';
import 'database/local_database.dart';
import 'features/onboarding/contacts_prompt_page.dart';
import 'features/work_days/presentation/add_work_day_page.dart';
import 'features/work_days/presentation/work_day_list_page.dart';

class App extends StatefulWidget {
  const App({super.key});

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  @override
  void initState() {
    super.initState();
  }

  // Home selection handled by ContactsPromptPage

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConstants.appName,
      home: FutureBuilder<List<int>>(
        future: Future.wait([
          LocalDatabase().getContactsCount(),
          LocalDatabase().getWorkDaysCount(),
        ]),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            // still loading, show blank to avoid flicker
            return const Scaffold(body: SizedBox.shrink());
          }
          final contacts = snapshot.data![0];
          final workDays = snapshot.data![1];
          if (workDays > 0) {
            return const WorkDayListPage();
          }
          if (contacts > 0) {
            return const AddWorkDayPage();
          }
          return const ContactsPromptPage();
        },
      ),
    );
  }
}
