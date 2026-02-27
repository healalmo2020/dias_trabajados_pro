import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'core/constants/app_constants.dart';
import 'core/localization/app_localizations.dart';
import 'core/localization/locale_controller.dart';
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
  final _localeController = LocaleController.instance;

  @override
  void initState() {
    super.initState();
    _localeController.loadSavedLocale();
  }

  // Home selection handled by ContactsPromptPage

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _localeController,
      builder: (context, _) => MaterialApp(
        title: AppConstants.appName,
        locale: _localeController.locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: FutureBuilder<List<int>>(
          future: Future.wait([
            LocalDatabase().getContactsCount(),
            LocalDatabase().getWorkDaysCount(),
          ]),
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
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
      ),
    );
  }
}
