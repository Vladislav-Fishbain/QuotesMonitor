#property strict
#include "..\..\Include\TestHelper.mqh"

namespace TestEUIndices
  {
   const string TestSymbols = "DE40, UK100"; // Европейские CFD-индексы

   bool Run()
     {
      Print("=== Тест: EU Indices ===");
      string symbols[];
      int count = StringSplit(TestSymbols, ',', symbols);
      int passed = 0, total = 0;

      for(int i = 0; i < count; i++)
        {
         StringTrimLeft(symbols[i]);
         StringTrimRight(symbols[i]);
         string sym = symbols[i];
         if(sym == "" || !SymbolSelect(sym, true)) continue;
         Sleep(150);

         total++; if(RunSessionCase("Среда 12:00 (День)",    sym, D'2026.12.16 12:00:00', true))  passed++;
         total++; if(RunSessionCase("Среда 23:15 (Перерыв)", sym, D'2026.12.16 23:15:00', false)) passed++;
         total++; if(RunSessionCase("Суббота 12:00 (Вых.)",  sym, D'2026.12.19 12:00:00', false)) passed++;
         total++; if(RunSessionCase("Воскресенье 12:00",     sym, D'2026.12.20 12:00:00', false)) passed++;
        }

      PrintFormat("=== Итог (EU Indices): %d из %d ===", passed, total);
      return (passed == total);
     }
  }
