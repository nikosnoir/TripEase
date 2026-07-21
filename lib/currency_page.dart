import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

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
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = "";

  Map<String, String> _availableCurrencies = {
    "USD": "United States Dollar",
    "MYR": "Malaysian Ringgit",
    "EUR": "Euro",
    "GBP": "British Pound",
    "JPY": "Japanese Yen",
    "SGD": "Singapore Dollar",
    "AUD": "Australian Dollar",
  };

  final Map<String, String> _currencyToCountry = {
    "AUD": "AU", "BGN": "BG", "BRL": "BR", "CAD": "CA", "CHF": "CH", "CNY": "CN",
    "CZK": "CZ", "DKK": "DK", "EUR": "EU", "GBP": "GB", "HKD": "HK", "HUF": "HU",
    "IDR": "ID", "ILS": "IL", "INR": "IN", "ISK": "IS", "JPY": "JP", "KRW": "KR",
    "MXN": "MX", "MYR": "MY", "NOK": "NO", "NZD": "NZ", "PHP": "PH", "PLN": "PL",
    "RON": "RO", "SEK": "SE", "SGD": "SG", "THB": "TH", "TRY": "TR", "USD": "US",
    "ZAR": "ZA"
  };

  final Map<String, String> _currencySymbols = {
    "USD": "\$", "EUR": "€", "GBP": "£", "JPY": "¥", "MYR": "RM", "SGD": "S\$",
    "AUD": "A\$", "CNY": "¥", "INR": "₹", "KRW": "₩", "THB": "฿", "IDR": "Rp",
    "PHP": "₱", "CAD": "C\$", "NZD": "NZ\$", "BRL": "R\$", "CHF": "CHF",
    "TRY": "₺", "HKD": "HK\$", "ZAR": "R", "ILS": "₪", "MXN": "\$", "NOK": "kr",
    "SEK": "kr", "DKK": "kr", "PLN": "zł", "HUF": "Ft", "CZK": "Kč", "BGN": "лв",
    "RON": "lei", "ISK": "kr"
  };

  String _getFlag(String currencyCode) {
    String countryCode = _currencyToCountry[currencyCode] ?? "";
    if (countryCode.isEmpty) return "🏳️";
    if (countryCode == "EU") return "🇪🇺";
    
    return countryCode.toUpperCase().split('').map((char) {
      return String.fromCharCode(char.codeUnitAt(0) + 127397);
    }).join();
  }

  Future<void> _fetchCurrencies() async {
    try {
      final res = await http.get(Uri.parse('https://api.frankfurter.app/currencies'));
      if (res.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(res.body);
        setState(() {
          _availableCurrencies = data.map((key, value) => MapEntry(key, value.toString()));
        });
      }
    } catch (e) {
      debugPrint("Error fetching currencies: $e");
    }
  }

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
    _saveCurrencies();
    _fetchRate();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  void initState() { 
    super.initState(); 
    _loadSavedCurrencies();
    _fetchCurrencies();
  }

  Future<void> _loadSavedCurrencies() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _from = prefs.getString('currency_from') ?? "USD";
      _to = prefs.getString('currency_to') ?? "MYR";
    });
    _fetchRate();
  }

  Future<void> _saveCurrencies() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('currency_from', _from);
    await prefs.setString('currency_to', _to);
  }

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
                _buildPickerWidget(_from, true),
                
                // FUNCTIONAL SWAP BUTTON
                IconButton(
                  icon: const Icon(Icons.sync_alt, color: Color(0xFF1E88E5), size: 30),
                  onPressed: _swapCurrencies,
                ),
                
                _buildPickerWidget(_to, false),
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
                    : Text("${_getSymbol(_to)} ${(_inputAmount * _rate).toStringAsFixed(2)}", 
                        style: TextStyle(
                          fontSize: 32, 
                          fontWeight: FontWeight.bold, 
                          color: Theme.of(context).brightness == Brightness.dark ? Colors.blue[200] : const Color(0xFF1E88E5)
                        )),
                  Text("1 $_from = ${_getSymbol(_to)} ${_rate.toStringAsFixed(4)} $_to", 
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

  String _getSymbol(String code) => _currencySymbols[code] ?? "";

  Widget _buildPickerWidget(String currentCode, bool isFrom) {
    return InkWell(
      onTap: () => _showSearchablePicker(isFrom),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFF1E88E5).withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFF1E88E5).withOpacity(0.2)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_getFlag(currentCode), style: const TextStyle(fontSize: 24)),
            const SizedBox(width: 8),
            Text(currentCode, style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1E88E5), fontSize: 16)),
            const Icon(Icons.arrow_drop_down, color: Color(0xFF1E88E5)),
          ],
        ),
      ),
    );
  }

  void _showSearchablePicker(bool isFrom) {
    _searchController.clear();
    _searchQuery = "";
    
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) {
          final isDark = Theme.of(context).brightness == Brightness.dark;
          final filteredKeys = _availableCurrencies.keys
              .where((key) => 
                key.toLowerCase().contains(_searchQuery.toLowerCase()) || 
                (_availableCurrencies[key]?.toLowerCase().contains(_searchQuery.toLowerCase()) ?? false))
              .toList()..sort();

          return Container(
            height: MediaQuery.of(context).size.height * 0.7,
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF121212) : Colors.white,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Column(
              children: [
                Container(
                  width: 40, height: 4,
                  margin: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(10)),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: TextField(
                    controller: _searchController,
                    autofocus: true,
                    decoration: InputDecoration(
                      hintText: "Search currency or country...",
                      prefixIcon: const Icon(Icons.search),
                      filled: true,
                      fillColor: isDark ? Colors.white10 : Colors.grey[100],
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                    ),
                    onChanged: (val) {
                      setModalState(() => _searchQuery = val);
                    },
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: ListView.builder(
                    itemCount: filteredKeys.length,
                    itemBuilder: (context, index) {
                      final code = filteredKeys[index];
                      final name = _availableCurrencies[code] ?? "";
                      final symbol = _getSymbol(code);
                      
                      return ListTile(
                        leading: Text(_getFlag(code), style: const TextStyle(fontSize: 28)),
                        title: Text("$code ($symbol)", style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text(name),
                        onTap: () {
                          setState(() {
                            if (isFrom) _from = code; else _to = code;
                          });
                          _saveCurrencies();
                          _fetchRate();
                          Navigator.pop(context);
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
