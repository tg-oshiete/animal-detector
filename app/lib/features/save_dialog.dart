import 'package:flutter/material.dart';

import '../domain/notebook.dart';
import 'journal.dart';

extension JournalActions on Journal {
  Future<bool> saveWithRetry(BuildContext context, Notebook next) {
    final route = ModalRoute.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    const failure = Text('Не удалось сохранить изменения');
    return save(
      next,
      shouldRetry: () async {
        // A delayed error should not open a modal over an unrelated screen.
        if (!context.mounted || !route.isCurrent) {
          if (messenger.mounted) {
            messenger.showSnackBar(const SnackBar(content: failure));
          }
          return false;
        }
        final retry = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            scrollable: true,
            title: failure,
            content: const Text(
              'Проверьте свободное место и доступ к хранилищу. Если история изменилась в другой вкладке, откройте приложение заново.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Отмена'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Повторить'),
              ),
            ],
          ),
        );
        return retry == true && context.mounted && route.isCurrent;
      },
    );
  }
}
