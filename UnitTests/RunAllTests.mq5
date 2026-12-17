#property strict

#include "TestStockSessions\Test_Crypto_24_7.mqh"
#include "TestStockSessions\Test_EU_Indices.mqh"
#include "TestStockSessions\Test_ForexMetals_24_5.mqh"
#include "TestStockSessions\Test_US_Stocks.mqh"

void OnStart()
  {
   Print(">>> СТАРТ ОБЩЕГО ПРОГОНА ЮНИТ-ТЕСТОВ <<<");
   
   bool allOk = true;
   allOk &= TestCrypto::Run();
   allOk &= TestEUIndices::Run();
   allOk &= TestForexMetals::Run();
   allOk &= TestUSStocks::Run();

   if(allOk)
      Print(">>> ВСЕ НАБОРЫ ТЕСТОВ УСПЕШНО ПРОЙДЕНЫ <<<");
   else
      Print(">>> ВНИМАНИЕ: ЕСТЬ ПРОВАЛЕННЫЕ ТЕСТЫ <<<");
  }
