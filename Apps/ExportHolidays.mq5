#property script_show_inputs
#property strict

#include "..\Include\CalendarUtils.mqh"

input int    DaysAhead  = 365;                  // На сколько дней вперёд выгрузить праздники
input string OutputFile = "holidays_cache.csv"; // Файл в MQL5\Files\

void OnStart()
  {
   datetime fromDate = TimeCurrent();
   datetime toDate   = fromDate + DaysAhead * 86400;

   SHolidayRecord records[];
   int count = CollectHolidaysFromCalendar(fromDate, toDate, records);
   if(count < 0)
     {
      PrintFormat("[ERROR] Ошибка обращения к календарю. Код: %d", GetLastError());
      return;
     }

   int h = FileOpen(OutputFile, FILE_WRITE | FILE_CSV | FILE_ANSI, ';', CP_UTF8);
   if(h == INVALID_HANDLE)
     {
      PrintFormat("[ERROR] Не удалось создать файл %s. Ошибка: %d", OutputFile, GetLastError());
      return;
     }

   for(int i = 0; i < count; i++)
      FileWrite(h, records[i].countryCode, records[i].dateStr, records[i].eventName);

   FileClose(h);
   PrintFormat("[SUCCESS] Выгружено %d праздничных дней в MQL5\\Files\\%s", count, OutputFile);
  }
