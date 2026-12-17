#property strict

// Проверка, является ли дата праздником в указанной стране (код ISO: "US", "DE", "GB", "JP" и т.д.)
bool IsCountryHoliday(const string countryCode, datetime targetDate, string &outHolidayName)
  {
   outHolidayName = "";
   
   // Начало и конец проверяемых суток (00:00:00 - 23:59:59)
   MqlDateTime dt;
   TimeToStruct(targetDate, dt);
   dt.hour = 0; dt.min = 0; dt.sec = 0;
   datetime dayStart = StructToTime(dt);
   datetime dayEnd   = dayStart + 86399;

   MqlCalendarValue values[];
   // Запрашиваем все события календаря за эти сутки по коду страны
   int count = CalendarValueHistory(values, dayStart, dayEnd, countryCode);
   if(count <= 0)
      return false;

   for(int i = 0; i < count; i++)
     {
      MqlCalendarEvent event;
      if(CalendarEventById(values[i].event_id, event))
        {
         // Проверяем, что событие имеет тип "Праздник / Выходной"
         if(event.type == CALENDAR_TYPE_HOLIDAY)
           {
            outHolidayName = event.name;
            return true;
           }
        }
     }
   return false;
  }
