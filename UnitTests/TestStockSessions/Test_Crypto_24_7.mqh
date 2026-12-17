#property strict
#include "..\..\Include\TestHelper.mqh"

namespace TestCrypto
  {
   const string TestSymbols = "BTCUSD, ETHUSD, LTCUSD, SOLUSD, XRPUSD";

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
            PrintFormat("[SKIP] Криптовалюта '%s' не найдена на сервере.", sym);
            continue;
           }
         Sleep(200);

         PrintFormat("=== Юнит-тесты расписания 24/7 для: %s ===", sym);

         totalCases++;
         if(RunSessionCase("Среда 12:00 (Будни)", sym, D'2026.12.16 12:00:00', true)) totalPassed++;

         totalCases++;
         if(RunSessionCase("Суббота 14:00 (Выходной 24/7)", sym, D'2026.12.19 14:00:00', true)) totalPassed++;

         totalCases++;
         if(RunSessionCase("Воскресенье 10:00 (Воскресенье 24/7)", sym, D'2026.12.20 10:00:00', true)) totalPassed++;

         totalCases++;
         if(RunSessionCase("Понедельник 03:00 (Ночь)", sym, D'2026.12.21 03:00:00', true)) totalPassed++;
        }

      PrintFormat("=== ИТОГ ТЕСТОВ (Crypto 24/7): пройдено %d из %d ===", totalPassed, totalCases);
      return (totalPassed == totalCases);
     }
  }
