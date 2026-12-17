#property strict
#include "..\..\Include\TestHelper.mqh"

namespace TestForexMetals
  {
   const string TestSymbols = "XAUUSD, XAUEUR, XAGUSD, EURUSD, GBPUSD, USDJPY, USDCHF"; // Инструменты с графиком 24/5

   bool Run()
     {
      string symbols[];
      int count = StringSplit(TestSymbols, ',', symbols);
      
      int totalPassed = 0;
      int totalCases  = 0;

      for(int i = 0; i < count; i++)
        {
         StringTrimLeft(symbols[i]);
         StringTrimRight(symbols[i]);
         string sym = symbols[i];
         if(sym == "") continue;

         if(!SymbolSelect(sym, true))
           {
            PrintFormat("[SKIP] Инструмент '%s' не найден на сервере.", sym);
            continue;
           }
         Sleep(200);

         PrintFormat("=== Юнит-тесты расписания 24/5 для: %s ===", sym);

         // 1. Суббота 14:00 (выходной — закрыто для всех)
         totalCases++;
         if(RunSessionCase("Суббота 14:00 (Выходной)", sym, D'2026.12.19 14:00:00', false)) totalPassed++;

         // 2. Воскресенье 10:00 (утро — закрыто для всех)
         totalCases++;
         if(RunSessionCase("Воскресенье 10:00 (До открытия)", sym, D'2026.12.20 10:00:00', false)) totalPassed++;

         // 3. Среда 09:00 (утро буднего дня — открыто для всех)
         totalCases++;
         if(RunSessionCase("Среда 09:00 (Утро)", sym, D'2026.12.16 09:00:00', true)) totalPassed++;

         // 4. Среда 17:30 (разгар торгов — открыто для всех)
         totalCases++;
         if(RunSessionCase("Среда 17:30 (Вечер)", sym, D'2026.12.16 17:30:00', true)) totalPassed++;
        }

      PrintFormat("=== ИТОГ ТЕСТОВ (Forex/Metals 24/5): пройдено %d из %d ===", totalPassed, totalCases);
      return (totalPassed == totalCases);
     }
  }
