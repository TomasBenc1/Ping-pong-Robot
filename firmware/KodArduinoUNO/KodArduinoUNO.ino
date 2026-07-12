//TODO zpětná kominkace na ESP32
/*
Program funguje na urovni seriove komunikace s pc nebo po seriove lince je schopen příjmat prikazy např. BLE modulu, motory done, servo done

Copyright Tomáš Benc
*/

//Deklarace globalních promených
String ESP_prikaz;
const int LED13 = 13;

int mode = 0;
int otaceni = 0;
float rychlost = 0;
int kadence = 0;
int rotace = 0;

bool stopServoMovement = false;
// testovavací promenee
bool pom = false;
int pom2 = 0;

//knihovny
#include <Servo.h>
//#include <SoftwareSerial.h>

#define bt_serial Serial

#define RX1 18 // GPIO pin pro RX1
#define TX1 18  // GPIO pin pro TX1

//Motor A(horní)
#define IN1_A 30
#define IN2_A 31
#define ENA_A 5

//Motor B(horní leva po smeru strely)
#define IN1_B 32
#define IN2_B 33
#define ENA_B 4

//Motor C(Dolní)
#define IN1_C 34
#define IN2_C 35
#define ENA_C 2

//Motor D
#define IN1_D 36
#define IN2_D 37
#define ENA_D 3


// Servo
#define Pin_servo 9
Servo servo1;

//funkce
void TurnMotorBForward(int v, int smer) //fce pro zapnutí motoru
{
  if(smer == 1)
  {
    analogWrite(ENA_B, v); //ovládání rychlosti
    digitalWrite(IN1_B, LOW);
    digitalWrite(IN2_B, HIGH);
  }
  else if(smer == 0)
  {
    analogWrite(ENA_B, v); //ovládání rychlosti
    digitalWrite(IN1_B, HIGH);
    digitalWrite(IN2_B, LOW);
  }
  
}

void TurnMotorAForward(int v, int smer)
{
  if(smer == 1)
  {
  analogWrite(ENA_A, v); 
  digitalWrite(IN1_A, HIGH);
  digitalWrite(IN2_A, LOW);
  }
  else if(smer == 0)
  {
    analogWrite(ENA_A, v); 
    digitalWrite(IN1_A, LOW);
    digitalWrite(IN2_A, HIGH);
  }

}

void TurnMotorCForward(int v, int smer)
{
  if(smer == 1)
  {
    analogWrite(ENA_C, v); 
    digitalWrite(IN1_C, HIGH); 
    digitalWrite(IN2_C, LOW); 
  }
  else if(smer == 0)
  {
    analogWrite(ENA_C, v); 
    digitalWrite(IN1_C, LOW); 
    digitalWrite(IN2_C, HIGH); 
  }
}

void TurnMotorDForward(int v)
{ 
  analogWrite(ENA_D, v); 
  digitalWrite(IN1_D, HIGH); 
  digitalWrite( IN2_D, LOW);
}

void ServoMove()
{

  if(otaceni == 1)
  {
    if (otaceni == 1) 
    {
      for (int angle = 0; angle <= 45; angle = angle + 5) {
        servo1.write(angle); 
        delay(75); // Čas na pohyb serva
      }
      for (int angle = 45; angle >= 0; angle = angle - 5) {
        servo1.write(angle);
        delay(75); // Čas na pohyb serva
      }
    } 
    else 
    {
    servo1.write(0); // Servo se zastaví ve výchozí pozici
    }
  }
}

void setup() 
{
  // incializace seriove komunikace 
  Serial.begin(9600);  
  bt_serial.begin(9600);
  Serial.println("Arduino ready");

  pinMode(LED13, OUTPUT); // test diody a komunikace
  digitalWrite(LED13, HIGH);
  
  // Servo pro otáčení
  servo1.attach(Pin_servo);
  servo1.write(0);
  // Vstupní piny motorů
  pinMode(IN1_A, OUTPUT);
  pinMode(IN2_A, OUTPUT);
  pinMode(ENA_A, OUTPUT);
 
  pinMode(IN1_B, OUTPUT);
  pinMode(IN2_B, OUTPUT);
  pinMode(ENA_B, OUTPUT);
 
  pinMode(IN1_C, OUTPUT); 
  pinMode(IN2_C, OUTPUT); 
  pinMode(ENA_C, OUTPUT); 

  pinMode(IN1_D, OUTPUT); 
  pinMode(IN2_D, OUTPUT); 
  pinMode(ENA_D, OUTPUT); 
  
}

void loop()
{
  if(bt_serial.available())
  {
    ESP_prikaz = bt_serial.readStringUntil('\n'); // precte prikaz po \n
    ESP_prikaz.trim();
    Serial.print("Prijat prikaz:" + ESP_prikaz + "\n");
    //Serial.println(ESP_prikaz); // Debug výpis přijatého příkazu
    
    if (ESP_prikaz.length() == 9)
    { 
      /*
      mode - vyber mezi standard(1) a nebo standard s rotací(2) nebo vypnuto(0)
      rychlost - rychlost vystrelu(0-255)
      kadence - pocet micku za minutu = RYCHLOST STRELBY (0-255)
      rotace -  vypla rotace, 1 top, 2 back, 3,4 side 
      */
      
      // kontrola délky,  9 znaků prvni znak je mod dalsi 3 jsou rychlost  a kadence nabíjení míčků a posledni je jestli se otaci 1 nebo 0
      mode = ESP_prikaz.substring(0, 1).toInt();
      rychlost = ESP_prikaz.substring(1, 4).toFloat();
      kadence = ESP_prikaz.substring(4, 7).toInt();
      rotace = ESP_prikaz.substring(7, 8).toInt();
      otaceni = ESP_prikaz.substring(8, 9).toInt();
      // moznost pridaní dalsích funkci

      // vypis prikazu pro debug
      Serial.print("Mode: ");
      Serial.println(mode);
      Serial.print("rychlost: ");
      Serial.println(rychlost);
      Serial.print("Otaceni: ");
      Serial.println(otaceni);
      Serial.print("Kadence: ");
      Serial.println(kadence);
      Serial.print("Rotace: ");
      Serial.println(rotace);      

      switch(mode)
      {
        case 0: // Off
          TurnMotorAForward(0, 1);
          TurnMotorBForward(0, 1);
          TurnMotorCForward(0, 1);
          TurnMotorDForward(0); 
          
          break;
        case 1: // přímé míčky
          TurnMotorAForward(rychlost, 1);
          TurnMotorBForward(rychlost, 1);
          TurnMotorCForward(rychlost, 1);
          TurnMotorDForward(kadence);
          break; 
        case 2: // výběr rotací míčku
          switch(rotace)
          {
            case 1:
              //kod pro top spin
              TurnMotorAForward(rychlost, 1);
              TurnMotorBForward(rychlost, 1);
              TurnMotorCForward(rychlost/2, 1);
              TurnMotorDForward(kadence);

              break;
            case 2:
              //kod pro back spin
              TurnMotorAForward(rychlost/2, 1);
              TurnMotorBForward(rychlost/2, 1);
              TurnMotorCForward(rychlost, 1);
              TurnMotorDForward(kadence);
              break;
            case 3:
              //kod pro levy sidespin
              TurnMotorAForward(rychlost, 1);
              TurnMotorBForward(rychlost/2, 1);
              TurnMotorCForward(rychlost, 1);
              TurnMotorDForward(kadence);
              break;
            case 4:
              //kod pro pravy sidespin
              //kod pro back spin
              TurnMotorAForward(rychlost/2, 1);
              TurnMotorBForward(rychlost, 1);
              TurnMotorCForward(rychlost, 1);
              TurnMotorDForward(kadence);
            break;
          }
        break;
      }
    }
    else
    {
      Serial.println("neplatný prikaz");
    }
  } 
  ServoMove();
}