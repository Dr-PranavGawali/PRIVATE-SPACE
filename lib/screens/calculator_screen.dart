import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';

class CalculatorScreen extends StatefulWidget {
  const CalculatorScreen({super.key});

  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends State<CalculatorScreen> {
  String _display = '0';
  String _expression = '';
  double? _firstOperand;
  String? _operator;
  bool _shouldResetDisplay = false;

  void _onDigit(String digit) {
    setState(() {
      if (_shouldResetDisplay || _display == '0') {
        _display = digit;
        _shouldResetDisplay = false;
      } else {
        _display += digit;
      }
    });
  }

  void _onDecimal() {
    setState(() {
      if (_shouldResetDisplay) {
        _display = '0.';
        _shouldResetDisplay = false;
      } else if (!_display.contains('.')) {
        _display += '.';
      }
    });
  }

  void _onClear() {
    setState(() {
      _display = '0';
      _expression = '';
      _firstOperand = null;
      _operator = null;
      _shouldResetDisplay = false;
    });
  }

  void _onBackspace() {
    setState(() {
      if (_shouldResetDisplay) return;
      if (_display.length <= 1) {
        _display = '0';
      } else {
        _display = _display.substring(0, _display.length - 1);
      }
    });
  }

  void _onOperator(String op) {
    setState(() {
      _firstOperand = double.tryParse(_display) ?? 0;
      _operator = op;
      _expression = '$_display $op';
      _shouldResetDisplay = true;
    });
  }

  void _onEquals() {
    if (_firstOperand == null || _operator == null) return;
    final secondOperand = double.tryParse(_display) ?? 0;
    double result = 0;

    switch (_operator) {
      case '+':
        result = _firstOperand! + secondOperand;
        break;
      case '-':
        result = _firstOperand! - secondOperand;
        break;
      case '×':
        result = _firstOperand! * secondOperand;
        break;
      case '÷':
        if (secondOperand == 0) {
          setState(() {
            _display = 'Error';
            _expression = '';
            _firstOperand = null;
            _operator = null;
            _shouldResetDisplay = true;
          });
          return;
        }
        result = _firstOperand! / secondOperand;
        break;
    }

    setState(() {
      _expression = '$_expression $_display =';
      _display = result == result.roundToDouble()
          ? result.toInt().toString()
          : result.toStringAsFixed(6).replaceFirst(RegExp(r'\.?0+$'), '');
      _firstOperand = null;
      _operator = null;
      _shouldResetDisplay = true;
    });
  }

  Widget _buildButton(
    String label, {
    required VoidCallback onTap,
    Color? backgroundColor,
    Color? textColor,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Expanded(
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Material(
          color: backgroundColor ??
              (isDark ? AppTheme.darkSurface : AppTheme.pureWhite),
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: onTap,
            child: Container(
              height: 68,
              alignment: Alignment.center,
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w600,
                  color: textColor ?? theme.colorScheme.onSurface,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Calculator')),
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
                    Text(
                      _expression,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                      ),
                    ),
                    const SizedBox(height: 8),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        _display,
                        style: theme.textTheme.displayMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
              child: Column(
                children: [
                  Row(
                    children: [
                      _buildButton('C',
                          onTap: _onClear, textColor: AppTheme.gold),
                      _buildButton('⌫', onTap: _onBackspace),
                      _buildButton('÷',
                          onTap: () => _onOperator('÷'),
                          textColor: AppTheme.gold),
                      _buildButton('×',
                          onTap: () => _onOperator('×'),
                          textColor: AppTheme.gold),
                    ],
                  ),
                  Row(
                    children: [
                      _buildButton('7', onTap: () => _onDigit('7')),
                      _buildButton('8', onTap: () => _onDigit('8')),
                      _buildButton('9', onTap: () => _onDigit('9')),
                      _buildButton('-',
                          onTap: () => _onOperator('-'),
                          textColor: AppTheme.gold),
                    ],
                  ),
                  Row(
                    children: [
                      _buildButton('4', onTap: () => _onDigit('4')),
                      _buildButton('5', onTap: () => _onDigit('5')),
                      _buildButton('6', onTap: () => _onDigit('6')),
                      _buildButton('+',
                          onTap: () => _onOperator('+'),
                          textColor: AppTheme.gold),
                    ],
                  ),
                  Row(
                    children: [
                      _buildButton('1', onTap: () => _onDigit('1')),
                      _buildButton('2', onTap: () => _onDigit('2')),
                      _buildButton('3', onTap: () => _onDigit('3')),
                      _buildButton(
                        '=',
                        onTap: _onEquals,
                        backgroundColor: AppTheme.gold,
                        textColor: AppTheme.deepBackground,
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      _buildButton('0', onTap: () => _onDigit('0')),
                      _buildButton('.', onTap: _onDecimal),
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
