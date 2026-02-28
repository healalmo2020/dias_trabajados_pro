import 'package:flutter/material.dart';
import '../../../core/localization/app_localizations.dart';

class WorkDaysCalendarPage extends StatefulWidget {
  final Set<DateTime> workedDates;

  const WorkDaysCalendarPage({super.key, required this.workedDates});

  @override
  State<WorkDaysCalendarPage> createState() => _WorkDaysCalendarPageState();
}

class _WorkDaysCalendarPageState extends State<WorkDaysCalendarPage> {
  late DateTime _displayedMonth;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _displayedMonth = DateTime(now.year, now.month, 1);
  }

  bool _isWorkedDay(DateTime date) {
    return widget.workedDates.contains(DateTime(date.year, date.month, date.day));
  }

  @override
  Widget build(BuildContext context) {
    final firstDay = DateTime(_displayedMonth.year, _displayedMonth.month, 1);
    final daysInMonth = DateUtils.getDaysInMonth(_displayedMonth.year, _displayedMonth.month);
    final leadingEmptyCells = (firstDay.weekday + 6) % 7;
    final totalCells = leadingEmptyCells + daysInMonth;
    const weekDays = ['L', 'M', 'M', 'J', 'V', 'S', 'D'];
    final now = DateTime.now();

    return Scaffold(
      backgroundColor: const Color(0xFF05071C),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const BackButton(color: Colors.white),
                  const SizedBox(width: 6),
                  Text(
                    context.tr('workedDays'),
                    style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFF171734),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () {
                        setState(() {
                          _displayedMonth = DateTime(_displayedMonth.year, _displayedMonth.month - 1, 1);
                        });
                      },
                      icon: const Icon(Icons.chevron_left, color: Colors.white),
                    ),
                    Expanded(
                      child: Center(
                        child: Text(
                          '${_displayedMonth.month.toString().padLeft(2, '0')}/${_displayedMonth.year}',
                          style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () {
                        setState(() {
                          _displayedMonth = DateTime(_displayedMonth.year, _displayedMonth.month + 1, 1);
                        });
                      },
                      icon: const Icon(Icons.chevron_right, color: Colors.white),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFF171734),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    Row(
                      children: weekDays
                          .map(
                            (w) => Expanded(
                              child: Center(
                                child: Text(
                                  w,
                                  style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.w700),
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                    const SizedBox(height: 8),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: totalCells,
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 7,
                        mainAxisSpacing: 8,
                        crossAxisSpacing: 8,
                        childAspectRatio: 1,
                      ),
                      itemBuilder: (context, index) {
                        if (index < leadingEmptyCells) {
                          return const SizedBox.shrink();
                        }

                        final day = index - leadingEmptyCells + 1;
                        final date = DateTime(_displayedMonth.year, _displayedMonth.month, day);
                        final worked = _isWorkedDay(date);
                        final isToday = date.year == now.year && date.month == now.month && date.day == now.day;

                        return Container(
                          decoration: BoxDecoration(
                            color: worked ? const Color(0xFF35D475) : const Color(0xFF10122A),
                            shape: BoxShape.circle,
                            border: isToday ? Border.all(color: const Color(0xFF5AA8FF), width: 2) : null,
                          ),
                          child: Center(
                            child: Text(
                              '$day',
                              style: TextStyle(
                                color: worked ? const Color(0xFF05071C) : Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Container(
                    width: 14,
                    height: 14,
                    decoration: const BoxDecoration(
                      color: Color(0xFF35D475),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    context.tr('workedDayLegend'),
                    style: const TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
