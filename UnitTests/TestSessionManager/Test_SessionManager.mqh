#property strict
#include "..\..\Include\SessionManager.mqh"

namespace TestSessionManager
  {
   bool Run()
     {
      Print("=== Юнит-тесты ООП-менеджера сессий и кэша праздников (SessionManager.mqh) ===");
      int passed = 0, total = 0;

      // 1. Создаём временный тестовый CSV с праздниками
      string testCsv = "unit_test_holidays.csv";
      int h = FileOpen(testCsv, FILE_WRITE | FILE_CSV | FILE_ANSI, ';', CP_UTF8);
      if(h != INVALID_HANDLE)
        {
         FileWrite(h, "US", "2026.12.25", "Christmas Day");
         FileWrite(h, "DE", "2026.12.25", "Christmas Day");
         FileWrite(h, "GB", "2026.12.28", "Boxing Day Observed");
         FileClose(h);
        }

      CHolidayCache cache;
      bool loaded = cache.LoadFromCsv(testCsv);

      total++;
      if(loaded && cache.Count() == 3)
        {
         Print("[PASS] CHolidayCache загрузил 3 записи из CSV");
         passed++;
        }
      else
        {
         Print("[FAIL] Ошибка загрузки CHolidayCache из CSV");
        }

      CSessionManager manager;
      manager.SetHolidayCache(GetPointer(cache));

      int secOpen = 0;

      // 2. Рождество 25 декабря 2026 (Пятница, 17:00) — закрыто для США и для глобального Форекса
      total++;
      bool usChristmas = manager.IsSessionOpen("EURUSD", D'2026.12.25 17:00:00', "US", secOpen);
      if(!usChristmas)
        {
         Print("[PASS] CSessionManager заблокировал сессию в праздник US (2026.12.25)");
         passed++;
        }
      else
        {
         Print("[FAIL] CSessionManager не учёл праздник US (2026.12.25)");
        }

      // 3. Перенос Boxing Day 28 декабря 2026 (Понедельник, 12:00) — выходной для GB, но рабочий для US
      total++;
      bool gbBoxing = manager.IsSessionOpen("EURUSD", D'2026.12.28 12:00:00', "GB", secOpen);
      if(!gbBoxing)
        {
         Print("[PASS] CSessionManager заблокировал сессию в праздник GB (2026.12.28)");
         passed++;
        }
      else
        {
         Print("[FAIL] CSessionManager не учёл праздник GB (2026.12.28)");
        }

      // 4. Криптовалюты ("NONE") игнорируют биржевые праздники (25 декабря должно быть true для BTCUSD, если он есть на сервере)
      if(SymbolInfoInteger("BTCUSD", SYMBOL_EXIST))
        {
         total++;
         bool btcChristmas = manager.IsSessionOpen("BTCUSD", D'2026.12.25 12:00:00', "NONE", secOpen);
         if(btcChristmas)
           {
            Print("[PASS] BTCUSD (регион NONE) остаётся открытым 25 декабря");
            passed++;
           }
         else
           {
            Print("[FAIL] BTCUSD ошибочно закрылся 25 декабря");
           }
        }

      // Удаляем временный тестовый CSV
      FileDelete(testCsv);

      PrintFormat("=== ИТОГ ТЕСТОВ (SessionManager): пройдено %d из %d ===", passed, total);
      return (passed == total);
     }
  }
