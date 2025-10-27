import 'package:flutter/material.dart';

void main() {
  runApp(const CalculatorApp());
}

class CalculatorApp extends StatelessWidget {
  const CalculatorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Basic Calculator',
      theme: ThemeData(primarySwatch: Colors.blue, useMaterial3: true),
      home: const CalculatorScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class CalculatorScreen extends StatefulWidget {
  const CalculatorScreen({super.key});

  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends State<CalculatorScreen> {
  String _input = '';
  String _output = '0';

  void _onButtonClick(String value) {
    setState(() {
      if (value == 'C') {
        _input = '';
        _output = '0';
      } else if (value == '⌫') {
        if (_input.isNotEmpty) {
          _input = _input.substring(0, _input.length - 1);
        }
      } else if (value == '=') {
        try {
          final result = _calculate(_input);
          // Format output: if integer-like, show without decimal
          if (result.isInfinite || result.isNaN) {
            _output = 'Error';
          } else if (result % 1 == 0) {
            _output = result.toInt().toString();
          } else {
            // limit to 10 decimal places and trim trailing zeros
            _output = result
                .toStringAsFixed(10)
                .replaceAll(RegExp(r'0+$'), '')
                .replaceAll(RegExp(r'\.$'), '');
          }
        } catch (e) {
          _output = 'Error';
        }
      } else {
        // Prevent two operators in a row (except allow '-' as unary when appropriate)
        if (_isOperatorChar(value)) {
          if (_input.isEmpty) {
            // allow minus as unary negative start
            if (value == '-') {
              _input += value;
            }
          } else {
            // if last char is operator, replace it with the new operator
            final last = _input[_input.length - 1];
            if (_isOperatorChar(last)) {
              _input = _input.substring(0, _input.length - 1) + value;
            } else {
              _input += value;
            }
          }
        } else {
          _input += value;
        }
      }
    });
  }

  // Expression evaluator using shunting-yard algorithm → RPN evaluation
  double _calculate(String input) {
    if (input.trim().isEmpty) return 0.0;

    // 1. Tokenize: numbers (including decimals) and operators (+ - * /)
    final tokens = <String>[];
    final buffer = StringBuffer();
    final ops = <String>{'+', '-', '×', '÷', '*', '/'};
    for (int i = 0; i < input.length; i++) {
      final ch = input[i];
      if ((ch.compareTo('0') >= 0 && ch.compareTo('9') <= 0) || ch == '.') {
        buffer.write(ch);
      } else if (ops.contains(ch)) {
        if (buffer.isNotEmpty) {
          tokens.add(buffer.toString());
          buffer.clear();
        }

        // handle unary minus: if '-' and (tokens empty or previous token is operator)
        if (ch == '-' && (tokens.isEmpty || ops.contains(tokens.last))) {
          // attach to number buffer as unary sign for next number
          buffer.write('-');
        } else {
          tokens.add(ch);
        }
      } else if (ch == ' ') {
        // ignore spaces
        continue;
      } else {
        throw FormatException('Invalid character: $ch');
      }
    }
    if (buffer.isNotEmpty) tokens.add(buffer.toString());

    if (tokens.isEmpty) return 0.0;

    // 2. Shunting-yard: infix tokens -> postfix (RPN)
    final outputQueue = <String>[];
    final operatorStack = <String>[];

    int precedence(String op) {
      if (op == '+' || op == '-') return 1;
      if (op == '×' || op == '*' || op == '÷' || op == '/') return 2;
      return 0;
    }

    bool isLeftAssociative(String op) {
      // all binary operators here are left-associative
      return true;
    }

    for (final token in tokens) {
      if (double.tryParse(token) != null) {
        outputQueue.add(token);
      } else if (ops.contains(token)) {
        while (operatorStack.isNotEmpty &&
            ops.contains(operatorStack.last) &&
            ((isLeftAssociative(token) &&
                    precedence(token) <= precedence(operatorStack.last)) ||
                (!isLeftAssociative(token) &&
                    precedence(token) < precedence(operatorStack.last)))) {
          outputQueue.add(operatorStack.removeLast());
        }
        operatorStack.add(token);
      } else {
        throw FormatException('Unknown token: $token');
      }
    }
    while (operatorStack.isNotEmpty) {
      final op = operatorStack.removeLast();
      if (!ops.contains(op)) throw FormatException('Mismatched operator: $op');
      outputQueue.add(op);
    }

    // 3. Evaluate RPN
    final evalStack = <double>[];
    for (final token in outputQueue) {
      if (double.tryParse(token) != null) {
        evalStack.add(double.parse(token));
      } else if (ops.contains(token)) {
        if (evalStack.length < 2) throw FormatException('Invalid expression');
        final b = evalStack.removeLast();
        final a = evalStack.removeLast();
        double res;
        switch (token) {
          case '+':
            res = a + b;
            break;
          case '-':
            res = a - b;
            break;
          case '×':
          case '*':
            res = a * b;
            break;
          case '÷':
          case '/':
            if (b == 0) throw FormatException('Division by zero');
            res = a / b;
            break;
          default:
            throw FormatException('Unknown operator: $token');
        }
        evalStack.add(res);
      } else {
        throw FormatException('Bad token in RPN: $token');
      }
    }

    if (evalStack.length != 1)
      throw FormatException('Invalid expression result');
    return evalStack.first;
  }

  bool _isOperator(String x) {
    return x == '+' || x == '-' || x == '×' || x == '÷' || x == '=';
  }

  bool _isOperatorChar(String x) {
    return x == '+' || x == '-' || x == '×' || x == '÷' || x == '*' || x == '/';
  }

  @override
  Widget build(BuildContext context) {
    // Changed buttons: added backspace '⌫' and kept clear 'C'
    final buttons = [
      '7', '8', '9', '÷',
      '4', '5', '6', '×',
      '1', '2', '3', '-',
      'C', '0', '⌫', '+',
      // '=' placed in a separate row to make it larger if desired; here we keep grid simple
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Basic Calculator'), centerTitle: true),
      body: SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            // Display area
            Expanded(
              child: Container(
                alignment: Alignment.bottomRight,
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    // Input expression
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      reverse: true,
                      child: Text(
                        _input,
                        style: const TextStyle(fontSize: 24, color: Colors.grey),
                      ),
                    ),
                    const SizedBox(height: 8),
                    // Output result
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      reverse: true,
                      child: Text(
                        _output,
                        style: const TextStyle(
                          fontSize: 48,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        
            // '=' row (full width) and button grid
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8.0),
              child: SizedBox(
                width: double.infinity,
                height: 70,
                child: ElevatedButton(
                  onPressed: () => _onButtonClick('='),
                  style: ElevatedButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    backgroundColor: Colors.green,
                  ),
                  child: const Text('=', style: TextStyle(fontSize: 28)),
                ),
              ),
            ),
            const SizedBox(height: 8),
        
            // Buttons grid
            GridView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
              shrinkWrap: true,
              itemCount: buttons.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 1.2,
              ),
              itemBuilder: (context, index) {
                final value = buttons[index];
                final isOp = _isOperator(value);
                final isClear = value == 'C';
                final isBack = value == '⌫';
                return ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isClear
                        ? Colors.redAccent
                        : isBack
                        ? Colors.grey[300]
                        : isOp
                        ? Colors.orange
                        : Colors.blueGrey[100],
                    foregroundColor: isClear || isOp
                        ? Colors.white
                        : Colors.black,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () => _onButtonClick(value),
                  child: Text(value, style: const TextStyle(fontSize: 22)),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
