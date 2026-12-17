#property strict
#include "..\..\Include\TestHelper.mqh"

namespace TestUSStocks
  {
   const string TestSymbols = "NVDA, MSFT, AAPL, AMD, INTC"; // Акции бирж США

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
            PrintFormat("[SKIP] Акция '%s' не найдена на сервере.", sym);
            continue;
           }
         Sleep(200);

         PrintFormat("=== Юнит-тесты расписания акций США для: %s ===", sym);

         // 1. Среда 09:00 (утро — биржа США ещё закрыта -> false)
         totalCases++;
         if(RunSessionCase("Среда 09:00 (До открытия биржи)", sym, D'2026.12.16 09:00:00', false)) totalPassed++;

         // 2. Среда 17:30 (разгар американской сессии -> true)
         totalCases++;
         if(RunSessionCase("Среда 17:30 (Биржа открыта)", sym, D'2026.12.16 17:30:00', true)) totalPassed++;

         // 3. Среда 23:30 (после закрытия биржи США -> false)
         totalCases++;
         if(RunSessionCase("Среда 23:30 (После закрытия биржи)", sym, D'2026.12.16 23:30:00', false)) totalPassed++;

         // 4. Суббота 17:30 (выходной, даже в рабочие часы -> false)
         totalCases++;
         if(RunSessionCase("Суббота 17:30 (Выходной)", sym, D'2026.12.19 17:30:00', false)) totalPassed++;
        }

      PrintFormat("=== ИТОГ ТЕСТОВ (Акции США): пройдено %d из %d ===", totalPassed, totalCases);
      return (totalPassed == totalCases);
     }
  }
