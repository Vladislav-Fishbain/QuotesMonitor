#property strict
#include "..\..\Include\CalendarUtils.mqh"

namespace TestCalendarHolidays
  {
   bool RunHolidayCase(string caseName, string countryCode, datetime mockDate, bool expectedHoliday)
     {
      string holidayName = "";
      bool actualHoliday = IsCountryHolidayInCalendar(countryCode, mockDate, holidayName);
      string dateStr = TimeToString(mockDate, TIME_DATE);

      if(actualHoliday == expectedHoliday)
        {
         PrintFormat("[PASS] %s | %s (%s) -> holiday: %s %s", 
                     caseName, countryCode, dateStr, 
                     actualHoliday ? "true" : "false",
                     actualHoliday ? "(" + holidayName + ")" : "");
         return true;
        }
      else
        {
         PrintFormat("[FAIL] %s | %s (%s) -> Ожидалось: %s, Получено: %s", 
                     caseName, countryCode, dateStr, 
                     expectedHoliday ? "true" : "false", 
                     actualHoliday ? "true" : "false");
         return false;
        }
     }

   bool Run()
     {
      Print("=== Юнит-тесты CalendarUtils.mqh ===");
      int passed = 0, total = 0;

      // Проверка точечных дат через IsCountryHolidayInCalendar
      total++; if(RunHolidayCase("США: Обычная среда",            "US", D'2026.12.16 12:00:00', false)) passed++;
      total++; if(RunHolidayCase("США: Рождество (25 дек)",       "US", D'2026.12.25 12:00:00', true))  passed++;
      total++; if(RunHolidayCase("Британия: Boxing Day (перенос)","GB", D'2026.12.28 12:00:00', true))  passed++;
      total++; if(RunHolidayCase("США: Новый год (1 янв)",        "US", D'2027.01.01 12:00:00', true))  passed++;

      // Проверка пакетной выгрузки CollectHolidaysFromCalendar на декабрь 2026
      SHolidayRecord records[];
      int collected = CollectHolidaysFromCalendar(D'2026.12.20 00:00:00', D'2026.12.31 23:59:59', records);
      total++;
      if(collected > 0)
        {
         PrintFormat("[PASS] Пакетная выгрузка за конец декабря 2026: собрано %d записей", collected);
         passed++;
        }
      else
        {
         Print("[FAIL] Пакетная выгрузка вернула 0 записей (или запущена из Service)");
        }

      PrintFormat("=== ИТОГ ТЕСТОВ (CalendarUtils): пройдено %d из %d ===", passed, total);
      return (passed == total);
     }
  }
