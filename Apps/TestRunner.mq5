#property script_show_inputs
#property strict

#include "..\UnitTests\TestStockSessions\Test_Crypto_24_7.mqh"
#include "..\UnitTests\TestStockSessions\Test_EU_Indices.mqh"
#include "..\UnitTests\TestStockSessions\Test_ForexMetals_24_5.mqh"
#include "..\UnitTests\TestStockSessions\Test_US_Stocks.mqh"
#include "..\UnitTests\TestCalendarHolidays\Test_CalendarHolidays.mqh"
#include "..\UnitTests\TestFeedDelay\Test_FeedDelay.mqh"

void OnStart()
  {
   Print("==================================================");
   Print(">>> СТАРТ ПОЛНОГО ПРОГОНА ЮНИТ-ТЕСТОВ <<<");
   Print("==================================================");
   
   bool allOk = true;
   allOk &= TestCrypto::Run();
   allOk &= TestEUIndices::Run();
   allOk &= TestForexMetals::Run();
   allOk &= TestUSStocks::Run();
   allOk &= TestCalendarHolidays::Run();
   allOk &= TestFeedDelay::Run();

   Print("==================================================");
   if(allOk)
      Print(">>> ИТОГ: ВСЕ ТЕСТЫ УСПЕШНО ПРОЙДЕНЫ <<<");
   else
      Print(">>> ИТОГ: ОБНАРУЖЕНЫ ОШИБКИ В ТЕСТАХ! <<<");
   Print("==================================================");
  }
