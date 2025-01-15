import 'package:flutter/material.dart';

class CounterButton extends StatelessWidget {
  final int count;
  final Function(int?) onCountChange;
  final Color? color;
  final bool isAddButtonDisabled;
  final VoidCallback? onAddDisabled;

  const CounterButton({
    super.key,
    required this.count,
    required this.onCountChange,
    this.color,
    this.isAddButtonDisabled = false,
    this.onAddDisabled,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 0.0),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
        height: 40,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton(
              onPressed: () {
                if (count > 1) {
                  onCountChange(count - 1);
                } else {
                  onCountChange(null);
                }
              },
              icon: Icon(Icons.remove, color: color ?? Colors.orange),
            ),
            SizedBox(
              width: 20,
              child: Text(
                count.toString(),
                style: const TextStyle(fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
            ),
            IconButton(
              onPressed: () {
                if (isAddButtonDisabled) {
                  onAddDisabled?.call();
                } else {
                  onCountChange(count + 1);
                }
              },
              icon: Icon(
                Icons.add,
                color:
                    isAddButtonDisabled ? Colors.grey : color ?? Colors.orange,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
