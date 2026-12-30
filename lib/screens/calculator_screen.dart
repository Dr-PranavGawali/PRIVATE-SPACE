import 'package:flutter/material.dart';
import 'private_space_screen.dart';

class CalculatorScreen extends StatefulWidget {
  const CalculatorScreen({super.key});

  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends State<CalculatorScreen> {
  static const String _secretCode = '20.21';

  String _expression = '';
  String _result = '0';

  void _onButtonPressed(String value) {
    setState(() {
      if (value == 'C') {
        _expression = '';
        _result = '0';
      } else if (value == '⌫') {
        if (_expression.isNotEmpty) {
          _expression = _expression.substring(0, _expression.length - 1);
        }
        _result = _expression.isEmpty ? '0' : _expression;
      } else if (value == '=') {
        _handleEquals();
      } else {
        // Prevent multiple dots in the same number segment
        if (value == '.') {
          final parts = _expression.split(RegExp(r'[+\-×÷]'));
          if (parts.isNotEmpty && parts.last.contains('.')) return;
        }
        _expression += value;
        _result = _expression;
      }
    });
  }

  void _handleEquals() {
    final trimmed = _expression.trim();

    // Secret unlock trigger
    if (trimmed == _secretCode) {
      _expression = '';
      _result = '0';
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const PrivateSpaceScreen()),
      );
      return;
    }

    if (trimmed.isEmpty) return;

    try {
      final evaluated = _evaluateExpression(trimmed);
      if (evaluated == evaluated.toInt()) {
        _result = evaluated.toInt().toString();
      } else {
        _result = evaluated
            .toStringAsFixed(6)
            .replaceFirst(RegExp(r'0+$'), '')
            .replaceFirst(RegExp(r'\.$'), '');
      }
      _expression = _result;
    } catch (_) {
      _result = 'Error';
    }
  }

  // Clean expression evaluator supporting +, -, ×, ÷ with operator precedence
  double _evaluateExpression(String expr) {
    final normalized = expr.replaceAll('×', '*').replaceAll('÷', '/');
    final tokens = RegExp(r'(\d+\.?\d*|[+\-*/])')
        .allMatches(normalized)
        .map((m) => m.group(0)!)
        .toList();

    if (tokens.isEmpty) return 0;

    // Handle * and / first
    final List<String> intermediate = [];
    int i = 0;
    while (i < tokens.length) {
      final token = tokens[i];
      if ((token == '*' || token == '/') &&
          intermediate.isNotEmpty &&
          i + 1 < tokens.length) {
        final left = double.parse(intermediate.removeLast());
        final right = double.parse(tokens[i + 1]);
        if (token == '/' && right == 0) {
          throw Exception('Division by zero');
        }
        intermediate.add((token == '*' ? left * right : left / right).toString());
        i += 2;
      } else {
        intermediate.add(token);
        i++;
      }
    }

    // Handle + and -
    double total = double.parse(intermediate[0]);
    for (int j = 1; j < intermediate.length - 1; j += 2) {
      final op = intermediate[j];
      final num = double.parse(intermediate[j + 1]);
      if (op == '+') total += num;
      if (op == '-') total -= num;
    }
    return total;
  }

  Widget _buildButton(
    String label, {
    Color? bgColor,
    Color? textColor,
    int flex = 1,
  }) {
    final theme = Theme.of(context);
    return Expanded(
      flex: flex,
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: ElevatedButton(
          onPressed: () => _onButtonPressed(label),
          style: ElevatedButton.styleFrom(
            backgroundColor: bgColor ?? theme.colorScheme.surfaceContainerHighest,
            foregroundColor: textColor ?? theme.colorScheme.onSurface,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            padding: const EdgeInsets.symmetric(vertical: 22),
          ),
          child: Text(
            label,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w600),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final opColor = theme.colorScheme.primaryContainer;
    final opText = theme.colorScheme.onPrimaryContainer;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Calculator'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                alignment: Alignment.bottomRight,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (_expression.isNotEmpty)
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        reverse: true,
                        child: Text(
                          _expression,
                          style: TextStyle(
                            fontSize: 22,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    const SizedBox(height: 8),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(
                        _result,
                        style: const TextStyle(
                          fontSize: 56,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: Column(
                children: [
                  Row(
                    children: [
                      _buildButton('C',
                          bgColor: theme.colorScheme.errorContainer,
                          textColor: theme.colorScheme.onErrorContainer),
                      _buildButton('⌫', bgColor: opColor, textColor: opText),
                      _buildButton('÷', bgColor: opColor, textColor: opText),
                      _buildButton('×', bgColor: opColor, textColor: opText),
                    ],
                  ),
                  Row(
                    children: [
                      _buildButton('7'),
                      _buildButton('8'),
                      _buildButton('9'),
                      _buildButton('-', bgColor: opColor, textColor: opText),
                    ],
                  ),
                  Row(
                    children: [
                      _buildButton('4'),
                      _buildButton('5'),
                      _buildButton('6'),
                      _buildButton('+', bgColor: opColor, textColor: opText),
                    ],
                  ),
                  Row(
                    children: [
                      _buildButton('1'),
                      _buildButton('2'),
                      _buildButton('3'),
                      _buildButton(
                        '=',
                        bgColor: theme.colorScheme.primary,
                        textColor: theme.colorScheme.onPrimary,
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      _buildButton('0', flex: 2),
                      _buildButton('.'),
                      _buildButton('00'),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
