
import 'dart:typed_data'; // Přidáno pro Uint8List
import 'package:flutter/material.dart'; 
import 'package:flutter_bluetooth_serial/flutter_bluetooth_serial.dart'; // Přidáno pro Bluetooth
import 'package:permission_handler/permission_handler.dart';  // Přidáno pro povolení Bluetooth
import 'dart:async'; // Přidáno pro Timer oapakované posílání

void main() {
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        appBar: AppBar(
          title: Padding(
            padding: const EdgeInsets.all(16.0),
            child: const Text('Ping-pong Robot'),
          ),
          backgroundColor: Colors.blue,
          centerTitle: true,
          titleTextStyle: TextStyle(fontSize: 25, fontWeight: FontWeight.bold, color: Colors.black),
        ),
        body: RobotOvladani(),
      ),
    );
  }
}
 
class RobotOvladani extends StatefulWidget {
  const RobotOvladani({super.key});

  @override
  _RobotOvladaniStav createState() => _RobotOvladaniStav();
}



class _RobotOvladaniStav extends State<RobotOvladani> {
  String mode = '1'; // Výchozí režim
  double rychlost = 255; // Výchozí rychlost motoru
  double kadence = 255; // Výchozí kadence
  bool otaceni = false; // Stav rotace
  String rotace = '1';
  
  BluetoothConnection? connection; // Připojení k BT
 // BluetoothDevice? zarizeni; // Zarizeni ktere je pripojene (ESP32)
  Timer? _timer; // Přidán timer
  bool automatickeOdesilani = false; // Stav automatického odesílání
  List<BluetoothDevice> _devicesList = [];

   @override
  void initState() {
    super.initState();
    _initializeBluetooth();  // Inicializace Bluetooth
  }


   // Inicializace funkce pro Bluetooth
  Future<void> _initializeBluetooth() async {
    // Povolení Bluetooth
    bool? isEnabled = await FlutterBluetoothSerial.instance.isEnabled;
    if (!isEnabled!) {
      await FlutterBluetoothSerial.instance.requestEnable();
    }

    // Vyhledání spárovaných zařízení do console 
    List<BluetoothDevice> devices = await FlutterBluetoothSerial.instance.getBondedDevices();
    print("Spárovaná zařízení:");
    devices.forEach((device) {
      print('${device.name} (${device.address})');
      
      // Připojení k zařízení ,,Natvrdo" vyreseno nejsipis show dilog který zobrazí spárovaná zařízení a umožní vybrat a spustí funkci _connectToDevice(device)
      /*
      if (device.name == "ESP32_Pingpong_Robot") {  // nazev bluetoot zarizeni 
        _connectToDevice(device);  // Připojení k zařízení
      }
      else if (device.address == "") { //nebo pripojit podle MAC adresy 
         _connectToDevice(device);
      }
      */
    });
  }

void _startScan() {
     FlutterBluetoothSerial.instance.startDiscovery().listen((device) {
    setState(() {
      _devicesList.add(device.device);
      
    });
  }, onDone: () {
    print("Scanning completed.");
  });
}

// Funkce pro spuštění nebo zastavení odesílání příkazů
void _startOrStopSending(bool start) {
  if (start) {
    // Spustíme opakované posílání příkazů každou sekundu
    if (_timer == null) {
      _timer = Timer.periodic(Duration(seconds: 3), (timer) {
        if (!automatickeOdesilani) {
          timer.cancel(); // Bezpečnostní opatření
          return;
        }
        String apPrikaz = vytvor_prikaz();
        print("Automatický příkaz: $apPrikaz");
        BT_send(apPrikaz);
      });
      print("Automatické odesílání spuštěno.");
    }
  } else {
    // Zastavení odesílání
    _timer?.cancel();
    _timer = null;
    print("Automatické odesílání zastaveno.");
  }

  // Nastavení stavu
  setState(() {
    automatickeOdesilani = start;
  });
}

  // Funkce pro získání povolení k Bluetooth
  Future<void> requestBluetoothPermission() async {
  if (await Permission.bluetoothConnect.request().isGranted) {
    print("Bluetooth permission granted");
  } else {
    print("Bluetooth permission denied");
    //TODO  OSETRIT ODMITNUTI 
  }
}

   // Funkce pro připojení k zařízení
  Future<void> _connectToDevice(BluetoothDevice device) async {
    try {
      connection = await BluetoothConnection.toAddress(device.address);
      print('Připojeno k zařízení: ${device.name}');
      // Po připojení spustíme automatické odesílání
      _startOrStopSending(true);
    } catch (e) {
      print('Chyba při připojování: $e');
      
    }
  }

// Funkce pro odpojení a zastavení odesílání
void _disconnect() {
  if (connection != null) {
    connection!.dispose();
    connection = null;
    _startOrStopSending(false);
    print("Bluetooth odpojeno.");
  }
}

  // Funkce pro generování stringu
  String vytvor_prikaz () {
   
    String spinning = otaceni ? '1' : '0';
    return "$mode${rychlost.toInt().toString().padLeft(3, '0')}${kadence.toInt().toString().padLeft(3, '0')}$rotace$spinning";
  }

  // Funkce pro odesílání příkazu přes Bluetooth
  void BT_send(String apPrikaz) {
    if (connection != null && connection!.isConnected) {
      connection!.output.add(Uint8List.fromList(apPrikaz.codeUnits));
      connection!.output.allSent.then((_) {
        print("Zpráva odeslána: $apPrikaz");
      });
    }
  }

  Future<void> _dialogBuilder(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (BuildContext context) {
      return AlertDialog(
        title: const Text('Bluetooth Devices'),
        //icon: Icon(Icons.bluetooth),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                FutureBuilder<List<BluetoothDevice>>(
                  future: FlutterBluetoothSerial.instance.getBondedDevices(),
                  builder: (BuildContext context, AsyncSnapshot<List<BluetoothDevice>> snapshot) {
                    if (snapshot.hasData) {
                      return Column(
                        children: snapshot.data!.map((device) {
                          return ListTile(
                            title: Text(device.name ?? 'Unknown Device'),
                            subtitle: Text(device.address),
                            onTap: () {
                              Navigator.of(context).pop();
                              _connectToDevice(device);
                            },
                          );
                        }).toList(),
                      );
                    } else {
                      return const CircularProgressIndicator();
                    }
                  },
                ),
              ],
            ),
          ),
        
        actions: <Widget>[
          Center(
            child: TextButton(
              style: TextButton.styleFrom(
                textStyle: Theme.of(context).textTheme.labelLarge,
              ),
              child: const Text('Okay'),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
          ),
        ],
      );
    },
  );
}

Future<void> _dialogBuilder2(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (BuildContext context) {
      return AlertDialog(
        title: const Text('Scan Devices'),
        content: SingleChildScrollView(
           child: Column(
            children: <Widget>[
              // Zde zobrazení zařízení ze seznamu _devicesList
              for (var device in _devicesList) 
                ListTile(
                  title: Text(device.name ?? 'Unknown Device'),  // Zobrazí název zařízení nebo "Unknown Device"
                  subtitle: Text(device.address),  // Zobrazí MAC adresu zařízení
                  onTap: () {
                    Navigator.of(context).pop();
                    _connectToDevice(device);  // Volání funkce pro připojení
                  },
                ),
            ],
          ), 
          ),
        actions: <Widget>[
          Center(
            child: TextButton(
              style: TextButton.styleFrom(
                textStyle: Theme.of(context).textTheme.labelLarge,
              ),
              child: const Text('Okay'),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
          ),
        ],
      );
    },
  );
}

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
            IconButton(            
              onPressed: () => _dialogBuilder(context),          
              icon: Icon(Icons.bluetooth, color: connection != null && connection!.isConnected ? Colors.green : Colors.red,),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white, // Červená pro odpojení
              ),
              onPressed: () {
                _startScan();
                _dialogBuilder2(context);
              },
              child: Text(
                "Scan",
                style: const TextStyle(fontSize: 20,color: Colors.black),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Text(
            'Vyberte režim:',
            style: const TextStyle(fontSize: 20),
          ),
        ),
        DropdownButton<String>(
          value: mode,
          items: const [
            DropdownMenuItem(value: '0', child: Text('Off')),
            DropdownMenuItem(value: '1', child: Text('Standard')),
            DropdownMenuItem(value: '2', child: Text('Nastavení rotací')),
            //DropdownMenuItem(value: '3', child: Text('Advanced Control')),
          ],
          onChanged: (value) {
            setState(() {
              mode = value!;
            });
          },
        ),
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Text(
            'Vyberte režim rotace:',
            style: const TextStyle(fontSize: 20),
          ),
        ),
        DropdownButton<String>(
          value: rotace,
          items: const [
            DropdownMenuItem(value: '1', child: Text('Topspin')),
            DropdownMenuItem(value: '2', child: Text('Backspin')),
            DropdownMenuItem(value: '3', child: Text('Sidespin Left')),
            DropdownMenuItem(value: '4', child: Text('Sidespin Right')),
            
          ],
          onChanged: (value) {
            setState(() {
              rotace = value!;
            });
          },
        ),
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Text(
            'Rychlost',
            style: const TextStyle(fontSize: 20),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Slider(
            value: rychlost,
            min: 0,
            max: 255,
            divisions: 255,
            label: "Rychlost: ${rychlost.toInt()}",
            onChanged: (value) {
              setState(() {
                rychlost = value;
              });
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Text(
            'Kadence',
            style: const TextStyle(fontSize: 20),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Slider(
            value: kadence,
            min: 0,
            max: 255,
            divisions: 255,
            label: "Kadence: ${kadence.toInt()}",
            onChanged: (value) {
              setState(() {
                kadence = value;
              });
            },
          ),
        ),        
        Padding(
          padding: const EdgeInsets.all(1.0), 
          child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: otaceni ? Colors.green : Colors.red,
              ),
              onPressed: () {
                setState(() {
                  otaceni = !otaceni;
                 });
              },
              child: Text(
                "Otaceni",
                style: const TextStyle(fontSize: 20, color: Colors.black),
              ),
            ),
            ],
            )
          ),
          Padding(
             padding: const EdgeInsets.all(2.0),
             child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
               children: [
                 ElevatedButton(
                   style: ElevatedButton.styleFrom(
                   backgroundColor: Colors.red, // Červená pro odpojení
             ),
             onPressed: () {
              _disconnect();
              },
              child: const Text(
                'Odpojit Bluetooth',
                style: TextStyle(fontSize: 20, color: Colors.black),
              ),
            ),
                ],
              ),
            )
        ],
    );
  }
}