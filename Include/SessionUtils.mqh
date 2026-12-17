#property strict

bool GetSessionStatusAtTime(string sym, datetime serverTime, int &secSinceOpenOut)
  {
   secSinceOpenOut = 0;
   MqlDateTime dt;
   TimeToStruct(serverTime, dt);
   
   ENUM_DAY_OF_WEEK day = (ENUM_DAY_OF_WEEK)dt.day_of_week;
   int secOfDay = dt.hour * 3600 + dt.min * 60 + dt.sec;
   
   datetime from, to;
   int idx = 0;
   bool quoteOpen = false;
   int quoteSecSinceOpen = 0;

   // 1. Проверяем сессию котировок
   while(SymbolInfoSessionQuote(sym, day, idx, from, to))
     {
      int fromSec = (int)(from % 86400);
      int toSec   = (int)(to % 86400);
      if(toSec == 0 && to > from) toSec = 86400;
      
      if(secOfDay >= fromSec && secOfDay < toSec)
        {
         quoteOpen = true;
         quoteSecSinceOpen = secOfDay - fromSec;
         break;
        }
      idx++;
     }
   if(!quoteOpen) return false;

   // 2. Проверяем реальную торговую сессию
   idx = 0;
   while(SymbolInfoSessionTrade(sym, day, idx, from, to))
     {
      int fromSec = (int)(from % 86400);
      int toSec   = (int)(to % 86400);
      if(toSec == 0 && to > from) toSec = 86400;
      
      if(secOfDay >= fromSec && secOfDay < toSec)
        {
         int tradeSecSinceOpen = secOfDay - fromSec;
         secSinceOpenOut = MathMin(quoteSecSinceOpen, tradeSecSinceOpen);
         return true;
        }
      idx++;
     }
     
   return false;
  }
