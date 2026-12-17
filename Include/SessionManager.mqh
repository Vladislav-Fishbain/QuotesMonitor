#property strict

// Класс загрузки и хранения кэша праздников из CSV в памяти
class CHolidayCache
  {
private:
   string m_keys[]; // Храним ключи формата "US|2026.12.25" для быстрого поиска
   bool   m_isLoaded;

public:
   CHolidayCache() : m_isLoaded(false)
     {
      ArrayResize(m_keys, 0);
     }

   bool IsLoaded() const { return m_isLoaded; }
   int  Count()    const { return ArraySize(m_keys); }

   // Загрузка CSV-файла формата: COUNTRY;YYYY.MM.DD;EventName
   bool LoadFromCsv(const string fileName)
     {
      ArrayResize(m_keys, 0);
      m_isLoaded = false;

      string trimmedName = fileName;
      StringTrimLeft(trimmedName);
      StringTrimRight(trimmedName);
      if(trimmedName == "")
         return false;

      if(!FileIsExist(trimmedName))
        {
         PrintFormat("[WARN] Файл праздников '%s' не найден в MQL5\\Files\\. Проверка праздников по CSV отключена.", trimmedName);
         return false;
        }

      int h = FileOpen(trimmedName, FILE_READ | FILE_CSV | FILE_ANSI, ';', CP_UTF8);
      if(h == INVALID_HANDLE)
        {
         PrintFormat("[ERROR] Не удалось открыть файл праздников '%s'. Код: %d", trimmedName, GetLastError());
         return false;
        }

      while(!FileIsEnding(h))
        {
         string country = FileReadString(h);
         string dateStr = FileReadString(h);
         string evName  = FileReadString(h); // Вычитываем 3-ю колонку для перехода на следующую строку

         StringTrimLeft(country);
         StringTrimRight(country);
         StringToUpper(country);

         StringTrimLeft(dateStr);
         StringTrimRight(dateStr);

         if(country != "" && dateStr != "")
           {
            int sz = ArraySize(m_keys);
            ArrayResize(m_keys, sz + 1);
            m_keys[sz] = country + "|" + dateStr;
           }
        }

      FileClose(h);
      m_isLoaded = true;
      PrintFormat("[INIT] Загружено записей о праздниках из '%s': %d шт.", trimmedName, ArraySize(m_keys));
      return true;
     }

   // Проверка наличия праздника по коду страны и дате (YYYY.MM.DD)
   bool HasHoliday(const string countryCode, const string dateStr) const
     {
      if(!m_isLoaded) return false;

      string searchKey = countryCode + "|" + dateStr;
      int total = ArraySize(m_keys);
      for(int i = 0; i < total; i++)
        {
         if(m_keys[i] == searchKey)
            return true;
        }
      return false;
     }
  };

// Менеджер проверки торговых сессий и праздников
class CSessionManager
  {
private:
   const CHolidayCache* m_holidayCache;

   bool IsSymbolTradingDisabled(const string sym) const
     {
      ENUM_SYMBOL_TRADE_MODE mode = (ENUM_SYMBOL_TRADE_MODE)SymbolInfoInteger(sym, SYMBOL_TRADE_MODE);
      return (mode == SYMBOL_TRADE_MODE_DISABLED);
     }

   // Проверка праздничного дня на основе загруженного CHolidayCache
   bool IsHolidayDate(const string region, datetime serverTime) const
     {
      if(region == "NONE" || CheckPointer(m_holidayCache) == POINTER_INVALID || !m_holidayCache.IsLoaded())
         return false;

      string dateStr = TimeToString(serverTime, TIME_DATE); // Формат YYYY.MM.DD

      // Для глобального Форекса и металлов (24/5) выходными считаем только общие праздники (когда закрыты и США, и Европа/Британия)
      if(region == "GLOBAL_FX")
        {
         return (m_holidayCache.HasHoliday("US", dateStr) && 
                (m_holidayCache.HasHoliday("GB", dateStr) || m_holidayCache.HasHoliday("DE", dateStr)));
        }

      // Для региональных бирж ("US", "DE", "GB" и др.) проверяем напрямую по коду страны из CSV
      return m_holidayCache.HasHoliday(region, dateStr);
     }

   bool CheckSessionSchedule(const string sym, ENUM_DAY_OF_WEEK day, int secOfDay, bool isTradeSession, int &outSecSinceOpen) const
     {
      outSecSinceOpen = 0;
      datetime from, to;
      int idx = 0;

      while(isTradeSession ? SymbolInfoSessionTrade(sym, day, idx, from, to)
                           : SymbolInfoSessionQuote(sym, day, idx, from, to))
        {
         int fromSec = (int)(from % 86400);
         int toSec   = (int)(to % 86400);
         if(toSec == 0 && to > from) toSec = 86400;

         if(secOfDay >= fromSec && secOfDay < toSec)
           {
            outSecSinceOpen = secOfDay - fromSec;
            return true;
           }
         idx++;
        }
      return false;
     }

public:
   CSessionManager() : m_holidayCache(NULL) {}

   void SetHolidayCache(const CHolidayCache* cache)
     {
      m_holidayCache = cache;
     }

   bool IsSessionOpen(const string sym, datetime serverTime, const string holidayRegion, int &outSecSinceOpen, bool checkLiveBrokerMode = false) const
     {
      outSecSinceOpen = 0;

      if(checkLiveBrokerMode && IsSymbolTradingDisabled(sym))
         return false;

      if(IsHolidayDate(holidayRegion, serverTime))
         return false;

      MqlDateTime dt;
      TimeToStruct(serverTime, dt);
      ENUM_DAY_OF_WEEK day = (ENUM_DAY_OF_WEEK)dt.day_of_week;
      int secOfDay = dt.hour * 3600 + dt.min * 60 + dt.sec;

      int quoteSec = 0;
      if(!CheckSessionSchedule(sym, day, secOfDay, false, quoteSec))
         return false;

      int tradeSec = 0;
      if(!CheckSessionSchedule(sym, day, secOfDay, true, tradeSec))
         return false;

      outSecSinceOpen = MathMin(quoteSec, tradeSec);
      return true;
     }
  };
