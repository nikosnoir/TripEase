import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

// --- CURRENCY PAGE ---
class CurrencyPage extends StatefulWidget {
  const CurrencyPage({super.key});
  @override
  State<CurrencyPage> createState() => _CurrencyPageState();
}

class _CurrencyPageState extends State<CurrencyPage> {
  double _rate = 1.0;
  double _inputAmount = 1.0;
  String _from = "USD";
  String _to = "MYR";
  bool _isLoading = false;

  Future<void> _fetchRate() async {
    if (_from == _to) { setState(() => _rate = 1.0); return; }
    setState(() => _isLoading = true);
    try {
      final res = await http.get(Uri.parse('https://api.frankfurter.app/latest?from=$_from&to=$_to'));
      final data = json.decode(res.body);
      setState(() {
        _rate = data['rates'][_to];
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  void _swapCurrencies() {
    setState(() {
      final temp = _from;
      _from = _to;
      _to = temp;
    });
    _fetchRate();
  }

  @override
  void initState() { super.initState(); _fetchRate(); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Currency Converter")),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            TextField(
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: "Amount", border: OutlineInputBorder(), prefixIcon: Icon(Icons.wallet)),
              onChanged: (v) => setState(() => _inputAmount = double.tryParse(v) ?? 0.0),
            ),
            const SizedBox(height: 25),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildPicker(_from, (v) { setState(() => _from = v!); _fetchRate(); }),
                
                // FUNCTIONAL SWAP BUTTON
                IconButton(
                  icon: const Icon(Icons.sync_alt, color: Color(0xFF1E88E5), size: 30),
                  onPressed: _swapCurrencies,
                ),
                
                _buildPicker(_to, (v) { setState(() => _to = v!); _fetchRate(); }),
              ],
            ),
            const SizedBox(height: 40),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(25),
              decoration: BoxDecoration(
                color: Theme.of(context).brightness == Brightness.dark 
                    ? Colors.blue.shade900.withOpacity(0.2) 
                    : Colors.blue.shade50, 
                borderRadius: BorderRadius.circular(15)
              ),
              child: Column(
                children: [
                  Text(
                    "Result",
                    style: TextStyle(
                      color: Theme.of(context).brightness == Brightness.dark ? Colors.white70 : Colors.black87
                    ),
                  ),
                  const SizedBox(height: 10),
                  _isLoading 
                    ? const CircularProgressIndicator() 
                    : Text("${(_inputAmount * _rate).toStringAsFixed(2)} $_to", 
                        style: TextStyle(
                          fontSize: 32, 
                          fontWeight: FontWeight.bold, 
                          color: Theme.of(context).brightness == Brightness.dark ? Colors.blue[200] : const Color(0xFF1E88E5)
                        )),
                  Text("1 $_from = ${_rate.toStringAsFixed(4)} $_to", 
                    style: TextStyle(
                      color: Theme.of(context).brightness == Brightness.dark ? Colors.white60 : Colors.grey, 
                      fontSize: 12
                    )),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPicker(String val, Function(String?) onChange) {
    return DropdownButton<String>(
      value: val,
      items: ["USD", "EUR", "GBP", "JPY", "MYR", "SGD", "AUD"]
          .map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
      onChanged: onChange,
    );
  }
}