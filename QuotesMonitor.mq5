#property service
#property script_show_inputs
#include "Include\SessionUtils.mqh"
#include "UnitTests\TestRunner.mqh"

enum ENUM_TEST_MODE
  {
   TEST_MODE_OFF,           // Выключено (сразу запуск сервиса)
   TEST_MODE_STRICT_GATE,   // Прогнать тесты перед стартом (остановить сервис при ошибке)
   TEST_MODE_ONLY_TESTS     // Только прогнать юнит-тесты и завершить работу
  };

// === НАСТРОЙКИ СЕРВИСА ===
input ENUM_TEST_MODE TestMode = TEST_MODE_STRICT_GATE; // Режим запуска юнит-тестов
input string SymbolsInput    = "XAUUSD, XAUEUR, EURUSD"; // Тикеры через запятую
input string StateFileName   = "quotes_status.json";     // Имя JSON-файла
input int    PollIntervalSec = 10;                       // Интервал обновления файла (сек)
input int    WindowSec       = 60;                       // Окно расчета среднего интервала (сек)

string g_customSymbols[];

// Разбор пользовательского списка тикеров из Inputs
void InitCustomSymbols()
  {
   ArrayResize(g_customSymbols, 0);
   if(SymbolsInput == "") return;
   
   string parts[];
   int count = StringSplit(SymbolsInput, ',', parts);
   for(int i = 0; i < count; i++)
     {
      StringTrimLeft(parts[i]);
      StringTrimRight(parts[i]);
      if(parts[i] == "") continue;
      
      int sz = ArraySize(g_customSymbols);
      ArrayResize(g_customSymbols, sz + 1);
      g_customSymbols[sz] = parts[i];
     }
  }

// Поиск точного имени символа на сервере (без учета регистра)
string FindExactSymbolOnServer(string requestedName)
  {
   string reqUpper = requestedName;
   StringToUpper(reqUpper);
   
   int total = SymbolsTotal(false);
   for(int i = 0; i < total; i++)
     {
      string sym = SymbolName(i, false);
      string symUpper = sym;
      StringToUpper(symUpper);
      if(symUpper == reqUpper)
         return sym;
     }
   return "";
  }

// Расчет среднего интервала тиков с поправкой на первую минуту после открытия сессии
double CalcAvgInterval(string sym, datetime serverTime, int secSinceSessionOpen)
  {
   int effectiveWindow = (secSinceSessionOpen > 0 && secSinceSessionOpen < WindowSec) 
                         ? secSinceSessionOpen 
                         : WindowSec;
   if(effectiveWindow <= 0) return -1.0;

   MqlTick ticks[];
   ulong fromMs = (ulong)(serverTime - effectiveWindow) * 1000;
   ulong toMs   = (ulong)serverTime * 1000;
   
   int count = CopyTicksRange(sym, ticks, COPY_TICKS_ALL, fromMs, toMs);
   if(count <= 0) return -1.0;
   
   return (double)effectiveWindow / (double)count;
  }

// Атомарная перезапись файла состояния через временный .tmp файл
void SaveStateAtomic(string fileName, string jsonContent)
  {
   string tmpFile = fileName + ".tmp";
   int h = FileOpen(tmpFile, FILE_WRITE | FILE_TXT | FILE_ANSI, '\n', CP_UTF8);
   if(h != INVALID_HANDLE)
     {
      FileWriteString(h, jsonContent);
      FileClose(h);
      if(!FileMove(tmpFile, 0, fileName, FILE_REWRITE))
         PrintFormat("[ERROR] Не удалось обновить файл '%s'. Код ошибки: %d", fileName, GetLastError());
     }
   else
     {
      PrintFormat("[ERROR] Не удалось создать временный файл '%s'. Проверьте имя файла. Код ошибки: %d", tmpFile, GetLastError());
     }
  }

// Главный цикл фонового сервиса
void OnStart()
  {
   // 0. Этап прогона юнит-тестов перед стартом сервиса
   if(TestMode != TEST_MODE_OFF)
     {
      bool testsPassed = UnitTests::RunAll();
      
      if(TestMode == TEST_MODE_ONLY_TESTS)
        {
         Print("[TEST] Прогон юнит-тестов завершён.");
         return;
        }
        
      if(!testsPassed && TestMode == TEST_MODE_STRICT_GATE)
        {
         Print("[CRITICAL] Юнит-тесты провалены! Запуск сервиса QuotesMonitor заблокирован.");
         return;
        }
     }

   // 1. Принт при запуске
   PrintFormat("[START] Сервис QuotesMonitor запущен (интервал опроса: %d сек, окно: %d сек).", PollIntervalSec, WindowSec);

   // 2. Проверка корректности входных параметров (ошибки ввода)
   if(PollIntervalSec <= 0 || WindowSec <= 0)
     {
      Print("[ERROR] Неверные параметры: интервал опроса и окно расчета должны быть больше 0!");
      return;
     }

   InitCustomSymbols();
   int customCount = ArraySize(g_customSymbols);
   if(customCount == 0)
      Print("[WARN] Список тикеров пуст — в JSON будет передаваться пустой массив symbols[].");

   string targetFile = StateFileName;
   StringTrimLeft(targetFile);
   StringTrimRight(targetFile);
   if(targetFile == "")
     {
      targetFile = "quotes_status.json";
      Print("[WARN] Имя файла не указано, используется имя по умолчанию: quotes_status.json");
     }

   // 3. Принт полного пути к файлу
   PrintFormat("[FILE] Путь к JSON-файлу: %s\\MQL5\\Files\\%s", TerminalInfoString(TERMINAL_DATA_PATH), targetFile);
   
   // 4. Проверка существования каждого введённого тикера на сервере
   int validSymbolsCount = 0;
   for(int i = 0; i < customCount; i++)
     {
      string exactSym = FindExactSymbolOnServer(g_customSymbols[i]);
      if(exactSym != "")
        {
         SymbolSelect(exactSym, true);
         validSymbolsCount++;
        }
      else
        {
         PrintFormat("[ERROR] Неверно введен тикер '%s' — инструмент не найден на сервере!", g_customSymbols[i]);
        }
     }
     
   Sleep(2000);
   int serverGmtOffset = (int)(TimeTradeServer() - TimeGMT());

   while(!IsStopped())
     {
      bool isConnected = (bool)TerminalInfoInteger(TERMINAL_CONNECTED);
      datetime gmtNow = TimeGMT();
      
      if(isConnected)
         serverGmtOffset = (int)(TimeTradeServer() - gmtNow);
         
      datetime currentSrvTime = gmtNow + serverGmtOffset;
      string itemsJson = "";
      int addedCount = 0;
      
      for(int i = 0; i < customCount; i++)
        {
         string exactSym = FindExactSymbolOnServer(g_customSymbols[i]);
         if(exactSym == "") continue;
           
         if(!SymbolInfoInteger(exactSym, SYMBOL_SELECT))
            SymbolSelect(exactSym, true);
            
         int secSinceOpen = 0;
         bool sessionOpen = GetSessionStatusAtTime(exactSym, serverGmtOffset, secSinceOpen);
         
         string idleStr = "null";
         string intervalStr = "null";
         
         if(sessionOpen && isConnected)
           {
            datetime lastTick = (datetime)SymbolInfoInteger(exactSym, SYMBOL_TIME);
            if(lastTick > 0)
              {
               long idle = (long)(currentSrvTime - lastTick);
               if(idle < 0) idle = 0;
               idleStr = IntegerToString(idle);
              }
              
            double avgInt = CalcAvgInterval(exactSym, currentSrvTime, secSinceOpen);
            if(avgInt > 0)
               intervalStr = DoubleToString(avgInt, 2);
           }
           
         if(addedCount > 0) itemsJson += ",\n";
         itemsJson += StringFormat("    {\n      \"symbol\": \"%s\",\n      \"session_open\": %s,\n      \"idle_sec\": %s,\n      \"avg_interval_sec\": %s\n    }",
                                   exactSym, sessionOpen ? "true" : "false", idleStr, intervalStr);
         addedCount++;
        }
        
      string finalJson = "";
      if(addedCount > 0)
         finalJson = StringFormat("{\n  \"timestamp\": %I64d,\n  \"terminal_connected\": %s,\n  \"symbols\": [\n%s\n  ]\n}",
                                  (long)gmtNow, isConnected ? "true" : "false", itemsJson);
      else
         finalJson = StringFormat("{\n  \"timestamp\": %I64d,\n  \"terminal_connected\": %s,\n  \"symbols\": []\n}",
                                  (long)gmtNow, isConnected ? "true" : "false");
                                      
      SaveStateAtomic(targetFile, finalJson);
      
      int steps = (PollIntervalSec * 1000) / 100;
      for(int s = 0; s < steps && !IsStopped(); s++)
         Sleep(100);
     }

   // 5. Принт при остановке
   Print("[STOP] Сервис QuotesMonitor остановлен.");
  }
