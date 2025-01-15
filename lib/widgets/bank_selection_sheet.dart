import 'package:flutter/material.dart';
import '../../../services/theme_service.dart';

class BankSelectionSheet extends StatelessWidget {
  final List<String> bankList;
  final String? selectedBank;

  const BankSelectionSheet({
    super.key,
    required this.bankList,
    this.selectedBank,
  });

  @override
  Widget build(BuildContext context) {
    final typo = context.typo;
    final color = context.color;

    return Container(
      height: MediaQuery.of(context).size.height * 0.6,
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Text('은행 선택', style: typo.headline3),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: ListView.builder(
              itemCount: bankList.length,
              itemBuilder: (context, index) {
                final bank = bankList[index];
                final isSelected = bank == selectedBank;

                return InkWell(
                  onTap: () => Navigator.pop(context, bank),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 16,
                    ),
                    color: isSelected ? color.hintContainer : null,
                    child: Text(
                      bank,
                      style: typo.headline4.copyWith(
                        color: isSelected ? color.primary : color.text,
                        fontWeight: isSelected ? typo.semiBold : null,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
