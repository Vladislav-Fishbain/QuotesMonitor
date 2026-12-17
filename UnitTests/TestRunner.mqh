#property strict

#include "TestStockSessions\Test_Crypto_24_7.mqh"
#include "TestStockSessions\Test_EU_Indices.mqh"
#include "TestStockSessions\Test_ForexMetals_24_5.mqh"
#include "TestStockSessions\Test_US_Stocks.mqh"
#include "TestCalendarHolidays\Test_CalendarHolidays.mqh"
#include "TestFeedDelay\Test_FeedDelay.mqh"

namespace UnitTests
  {
   bool RunAll()
     {
      Print(">>> [SELF-TEST] Запуск всех юнит-тестов QuotesMonitor <<<");
      
      bool allOk = true;
      allOk &= TestCrypto::Run();
      allOk &= TestEUIndices::Run();
      allOk &= TestForexMetals::Run();
      allOk &= TestUSStocks::Run();
      allOk &= TestCalendarHolidays::Run();
	   allOk &= TestFeedDelay::Run();

      if(allOk)
         Print(">>> [SELF-TEST] УСПЕХ: Все тесты пройдены <<<");
      else
         Print(">>> [SELF-TEST] ОШИБКА: Обнаружены сбои в тестах! <<<");

      return allOk;
     }
  }
