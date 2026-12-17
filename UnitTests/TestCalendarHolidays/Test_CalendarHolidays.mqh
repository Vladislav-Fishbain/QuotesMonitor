#property strict

namespace TestCalendarHolidays
  {
   // Вспомогательная функция проверки праздника по встроенному календарю MT5
   bool IsCountryHoliday(const string countryCode, datetime targetDate, string &outHolidayName)
     {
      outHolidayName = "";
      
      MqlDateTime dt;
      TimeToStruct(targetDate, dt);
      dt.hour = 0; dt.min = 0; dt.sec = 0;
      datetime dayStart = StructToTime(dt);
      datetime dayEnd   = dayStart + 86399;

      MqlCalendarValue values[];
      ResetLastError();
      int count = CalendarValueHistory(values, dayStart, dayEnd, countryCode);
      
      if(count < 0)
        {
         PrintFormat("[ERR_API] CalendarValueHistory вернул ошибку %d (возможно, запуск из Service вместо Script/EA)", GetLastError());
         return false;
        }
      if(count == 0)
         return false;

      for(int i = 0; i < count; i++)
        {
         MqlCalendarEvent event;
         if(CalendarEventById(values[i].event_id, event))
           {
            if(event.type == CALENDAR_TYPE_HOLIDAY)
              {
               outHolidayName = event.name;
               return true;
              }
           }
        }
      return false;
     }

   // Единичный кейс проверки (по аналогии с RunSessionCase)
   bool RunHolidayCase(string caseName, string countryCode, datetime mockDate, bool expectedHoliday)
     {
      string holidayName = "";
      bool actualHoliday = IsCountryHoliday(countryCode, mockDate, holidayName);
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
         PrintFormat("[FAIL] %s | %s (%s) -> Ожидалось: %s, Получено: %s %s", 
                     caseName, countryCode, dateStr, 
                     expectedHoliday ? "true" : "false", 
                     actualHoliday ? "true" : "false",
                     holidayName != "" ? "(" + holidayName + ")" : "");
         return false;
        }
     }

   // Запуск всех проверок календаря
   bool Run()
     {
      Print("=== Юнит-тесты встроенного календаря праздников (CalendarValueHistory) ===");
      int passed = 0;
      int total  = 0;

      // 1. Обычный будний день (Среда, 16 декабря 2026) — праздников быть не должно
      total++; if(RunHolidayCase("США: Обычная среда",       "US", D'2026.12.16 12:00:00', false)) passed++;
      total++; if(RunHolidayCase("Германия: Обычная среда",  "DE", D'2026.12.16 12:00:00', false)) passed++;
      total++; if(RunHolidayCase("Британия: Обычная среда",  "GB", D'2026.12.16 12:00:00', false)) passed++;

      // 2. Рождество (Пятница, 25 декабря 2026) — выходной во всех трех регионах
      total++; if(RunHolidayCase("США: Рождество (25 дек)",      "US", D'2026.12.25 12:00:00', true)) passed++;
      total++; if(RunHolidayCase("Германия: Рождество (25 дек)", "DE", D'2026.12.25 12:00:00', true)) passed++;
      total++; if(RunHolidayCase("Британия: Рождество (25 дек)", "GB", D'2026.12.25 12:00:00', true)) passed++;

      // 3. День подарков / Boxing Day (Суббота 26 дек -> перенос на Понедельник 28 дек 2026 в UK, но рабочий день в US)
      total++; if(RunHolidayCase("Британия: Boxing Day (перенос)", "GB", D'2026.12.28 12:00:00', true))  passed++;
      total++; if(RunHolidayCase("США: 28 декабря (рабочий)",      "US", D'2026.12.28 12:00:00', false)) passed++;

      // 4. Новый год (Пятница, 1 января 2027)
      total++; if(RunHolidayCase("США: Новый год (1 янв)",      "US", D'2027.01.01 12:00:00', true)) passed++;
      total++; if(RunHolidayCase("Германия: Новый год (1 янв)", "DE", D'2027.01.01 12:00:00', true)) passed++;

      PrintFormat("=== ИТОГ ТЕСТОВ (Calendar Holidays): пройдено %d из %d ===", passed, total);
      return (passed == total);
     }
  }
