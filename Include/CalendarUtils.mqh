#property strict

// Структура одной записи о празднике
struct SHolidayRecord
  {
   string countryCode;
   string dateStr;     // Формат YYYY.MM.DD
   string eventName;
  };

// 1. Протестированный метод проверки одного дня по календарю MT5
bool IsCountryHolidayInCalendar(const string countryCode, datetime targetDate, string &outHolidayName)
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
   if(count <= 0)
      return false;

   for(int i = 0; i < count; i++)
     {
      MqlCalendarEvent event;
      if(CalendarEventById(values[i].event_id, event) && event.type == CALENDAR_TYPE_HOLIDAY)
        {
         outHolidayName = event.name;
         return true;
        }
     }
   return false;
  }

// 2. Метод сбора всех праздников за период с использованием протестированной логики
int CollectHolidaysFromCalendar(datetime fromDate, datetime toDate, SHolidayRecord &outRecords[])
  {
   ArrayResize(outRecords, 0);
   
   MqlCalendarValue values[];
   int count = CalendarValueHistory(values, fromDate, toDate);
   if(count <= 0)
      return -1;

   for(int i = 0; i < count; i++)
     {
      MqlCalendarEvent event;
      if(CalendarEventById(values[i].event_id, event) && event.type == CALENDAR_TYPE_HOLIDAY)
        {
         MqlCalendarCountry country;
         if(CalendarCountryById(event.country_id, country))
           {
            int sz = ArraySize(outRecords);
            ArrayResize(outRecords, sz + 1);
            outRecords[sz].countryCode = country.code;
            outRecords[sz].dateStr     = TimeToString(values[i].time, TIME_DATE);
            outRecords[sz].eventName   = event.name;
           }
        }
     }
   return ArraySize(outRecords);
  }
