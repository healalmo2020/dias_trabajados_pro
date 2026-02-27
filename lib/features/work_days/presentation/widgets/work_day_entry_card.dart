import 'package:flutter/material.dart';
import '../../domain/work_day_model.dart';

class WorkDayEntryCard extends StatelessWidget {
  final WorkDayModel workDay;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const WorkDayEntryCard({
    super.key,
    required this.workDay,
    this.onEdit,
    this.onDelete,
  });

  String _formatDate(DateTime date) {
    const months = ['ene', 'feb', 'mar', 'abr', 'may', 'jun', 'jul', 'ago', 'sep', 'oct', 'nov', 'dic'];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  String _workTypeLabel(String type) {
    switch (type) {
      case 'con_carro':
        return 'Con Carro';
      case 'sin_carro':
        return 'Sin Carro';
      case 'produccion':
        return 'Producción';
      default:
        return type;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(16, 14, 14, 10),
      decoration: BoxDecoration(
        color: const Color(0xFF171734),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _formatDate(workDay.date),
                  style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w500),
                ),
              ),
              Text(
                '\$${workDay.amount.toStringAsFixed(2)}',
                style: const TextStyle(color: Color(0xFF2ED66D), fontSize: 18, fontWeight: FontWeight.w700),
              )
            ],
          ),
          const SizedBox(height: 2),
          Text(
            _workTypeLabel(workDay.type),
            style: const TextStyle(color: Colors.white70, fontSize: 16),
          ),
          if (onEdit != null || onDelete != null) ...[
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (onEdit != null)
                  IconButton(
                    onPressed: onEdit,
                    icon: const Icon(Icons.edit, color: Color(0xFF5AA8FF), size: 28),
                  ),
                if (onDelete != null)
                  IconButton(
                    onPressed: onDelete,
                    icon: const Icon(Icons.delete_outline, color: Color(0xFFFF4A4A), size: 30),
                  ),
              ],
            )
          ]
        ],
      ),
    );
  }
}