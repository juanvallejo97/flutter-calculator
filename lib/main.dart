import 'package:flutter/material.dart';
import 'package:expressions/expressions.dart';

void main() => runApp(const CalcApp());

class CalcApp extends StatelessWidget {
  const CalcApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CSC305 Calculator',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
        textTheme: const TextTheme(
          headlineMedium: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      home: const CalculatorScreen(),
    );
  }
}

class CalculatorScreen extends StatefulWidget {
  const CalculatorScreen({super.key});

  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends State<CalculatorScreen> {
  String _expr = '';          // what the user is typing
  String _accumulator = '';   // shows "2 + 3 * 4 = 14" after equals
  String _result = '0';       // live preview of evaluated result (or final)

  final _evaluator = const ExpressionEvaluator();

  // Characters that are operators
  final Set<String> _ops = {'+', '-', '×', '÷', '*', '/', '^'};

  void _onTap(String token) {
    setState(() {
      // Clear
      if (token == 'C') {
        _expr = '';
        _accumulator = '';
        _result = '0';
        return;
      }

      // Backspace
      if (token == '⌫') {
        if (_expr.isNotEmpty) _expr = _expr.substring(0, _expr.length - 1);
        _preview();
        return;
      }

      // Equals
      if (token == '=') {
        _finalize();
        return;
      }

      // Prevent two operators in a row
      if (_expr.isNotEmpty &&
          _ops.contains(token) &&
          _ops.contains(_expr[_expr.length - 1])) {
        _expr = _expr.substring(0, _expr.length - 1) + token;
      } else {
        _expr += token;
      }

      _preview();
    });
  }

  // Live preview of current expression result
  void _preview() {
    if (_expr.trim().isEmpty) {
      _result = '0';
      return;
    }
    final normalized = _normalize(_expr);
    try {
      final exp = Expression.parse(normalized);
      final value = _evaluator.eval(exp, const {});
      _result = _format(value);
    } catch (_) {
      // If parsing/eval fails while typing, don't scream—just show "…" preview
      _result = '…';
    }
  }

  // Evaluate and freeze accumulator line
  void _finalize() {
    if (_expr.trim().isEmpty) return;
    final normalized = _normalize(_expr);
    try {
      final exp = Expression.parse(normalized);
      final value = _evaluator.eval(exp, const {});
      final out = _format(value);
      _accumulator = '$_expr = $out';
      _expr = out; // allow chaining result into next calc
      _result = out;
    } on Exception catch (e) {
      _accumulator = 'Error';
      _result = _errorMessage(e);
    } catch (_) {
      _accumulator = 'Error';
      _result = 'Invalid expression';
    }
  }

  // Replace pretty symbols with parser-friendly tokens
  String _normalize(String s) =>
      s.replaceAll('×', '*').replaceAll('÷', '/');

  // Cheap number formatting
  String _format(dynamic v) {
    if (v is int) return v.toString();
    if (v is num) {
      // Trim trailing zeros
      final str = v.toStringAsFixed(12);
      final trimmed = str.replaceFirst(RegExp(r'\.?0+$'), '');
      return trimmed;
    }
    return v.toString();
  }

  String _errorMessage(Object e) {
    final msg = e.toString();
    if (msg.contains('Infinity') || msg.contains('NaN')) {
      return 'Math error';
    }
    if (msg.contains('Unexpected token') ||
        msg.contains('Unexpected end of input')) {
      return 'Invalid expression';
    }
    return 'Error';
    }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    final buttons = <String>[
      'C', '(', ')', '⌫',
      '7', '8', '9', '÷',
      '4', '5', '6', '×',
      '1', '2', '3', '-',
      '0', '.', '^', '+',
      '=', // will be made tall
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Calculator – Juan Vallejo'), // <- your name on screen
        backgroundColor: cs.primary,
        foregroundColor: cs.onPrimary,
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Accumulator + current input/result display
            Card(
              margin: const EdgeInsets.fromLTRB(12, 12, 12, 6),
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        _accumulator.isEmpty ? '—' : _accumulator,
                        style: Theme.of(context)
                            .textTheme
                            .bodyLarge
                            ?.copyWith(color: cs.outline),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      _expr.isEmpty ? '0' : _expr,
                      textAlign: TextAlign.right,
                      style: Theme.of(context)
                          .textTheme
                          .headlineMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _result,
                      textAlign: TextAlign.right,
                      style: Theme.of(context)
                          .textTheme
                          .titleLarge
                          ?.copyWith(color: cs.secondary),
                    ),
                  ],
                ),
              ),
            ),

            // Keypad
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final cols = 4;
                    final spacing = 8.0;
                    final itemW = (constraints.maxWidth - spacing * (cols - 1)) / cols;

                    return Wrap(
                      spacing: spacing,
                      runSpacing: spacing,
                      children: [
                        // First 20 buttons in a 5x4 grid (last row has +, = vertically)
                        for (int i = 0; i < buttons.length - 1; i++)
                          SizedBox(
                            width: itemW,
                            height: 64,
                            child: _CalcButton(
                              label: buttons[i],
                              onTap: () => _onTap(buttons[i]),
                              tone: _toneFor(buttons[i], context),
                            ),
                          ),
                        // Make '=' span full width
                        SizedBox(
                          width: constraints.maxWidth,
                          height: 64,
                          child: _CalcButton(
                            label: '=',
                            onTap: () => _onTap('='),
                            tone: _ButtonTone.primary,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  _ButtonTone _toneFor(String l, BuildContext ctx) {
    if (l == '=' || l == '+' || l == '-' || l == '×' || l == '÷' || l == '^') {
      return _ButtonTone.primary;
    }
    if (l == 'C' || l == '⌫') return _ButtonTone.danger;
    if (l == '(' || l == ')') return _ButtonTone.secondary;
    return _ButtonTone.neutral;
  }
}

// --- UI pieces ---------------------------------------------------------------

enum _ButtonTone { primary, secondary, danger, neutral }

class _CalcButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final _ButtonTone tone;

  const _CalcButton({
    required this.label,
    required this.onTap,
    required this.tone,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    Color bg;
    Color fg;
    switch (tone) {
      case _ButtonTone.primary:
        bg = cs.primary;
        fg = cs.onPrimary;
        break;
      case _ButtonTone.secondary:
        bg = cs.secondaryContainer;
        fg = cs.onSecondaryContainer;
        break;
      case _ButtonTone.danger:
        bg = cs.errorContainer;
        fg = cs.onErrorContainer;
        break;
      default:
        bg = cs.surfaceContainerHighest;
        fg = cs.onSurfaceVariant;
    }

    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: bg,
        foregroundColor: fg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
        elevation: 2,
      ),
      onPressed: onTap,
      child: Text(label),
    );
  }
}
