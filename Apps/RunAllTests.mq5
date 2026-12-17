#property script_show_inputs
#property strict

#include "..\UnitTests\TestRunner.mqh"
#include "..\UnitTests\TestCalendarHolidays\Test_CalendarHolidays.mqh"

void OnStart()
  {
   Print("==================================================");
   Print(">>> СТАРТ ПОЛНОГО ПРОГОНА ЮНИТ-ТЕСТОВ <<<");
   Print("==================================================");
   
   bool allOk = true;
   allOk &= UnitTests::RunAll();              // Тесты сессий
   allOk &= TestCalendarHolidays::Run();      // Тесты календаря праздников

   Print("==================================================");
   if(allOk)
      Print(">>> ИТОГ: ВСЕ ТЕСТЫ УСПЕШНО ПРОЙДЕНЫ <<<");
   else
      Print(">>> ИТОГ: ОБНАРУЖЕНЫ ОШИБКИ В ТЕСТАХ! <<<");
   Print("==================================================");
  }
