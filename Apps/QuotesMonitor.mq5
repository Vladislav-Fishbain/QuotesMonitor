#property service
#property script_show_inputs
#property strict

#include "..\Include\Security.mqh"

// === НАСТРОЙКИ СЕРВИСА ===
input string SymbolsInput     = "EURUSD, GBPUSD, USDJPY, USDCHF, USDCAD, AUDUSD, NZDUSD, XAUUSD, XAGUSD, DE40, UK100, US500, US100, AAPL, MSFT, NVDA, AMD, BTCUSD, ETHUSD";
input string StateFileName    = "quotes_status.json";
input string HolidaysFileName = "holidays_cache.csv"; // Имя CSV-файла с кэшем праздников
input int    PollIntervalSec  = 10;
input int    WindowSec        = 60;

// Класс атомарного сохранения JSON
class CJsonFileStorage
  {
private:
   string m_fileName;

public:
   CJsonFileStorage(const string fileName)
     {
      m_fileName = fileName;
      StringTrimLeft(m_fileName);
      StringTrimRight(m_fileName);
      if(m_fileName == "")
         m_fileName = "quotes_status.json";
     }

   string GetFullPath() const
     {
      return StringFormat("%s\\MQL5\\Files\\%s", TerminalInfoString(TERMINAL_DATA_PATH), m_fileName);
     }

   bool SaveAtomic(const string jsonContent) const
     {
      string tmpFile = m_fileName + ".tmp";
      int h = FileOpen(tmpFile, FILE_WRITE | FILE_TXT | FILE_ANSI, '\n', CP_UTF8);
      if(h == INVALID_HANDLE)
        {
         PrintFormat("[ERROR] Не удалось создать временный файл '%s'. Код: %d", tmpFile, GetLastError());
         return false;
        }

      FileWriteString(h, jsonContent);
      FileClose(h);

      if(!FileMove(tmpFile, 0, m_fileName, FILE_REWRITE))
        {
         PrintFormat("[ERROR] Не удалось обновить файл '%s'. Код: %d", m_fileName, GetLastError());
         return false;
        }
      return true;
     }
  };

// Класс-репозиторий для управления коллекцией ценных бумаг
class CSecurityRepository
  {
private:
   CSecurity*           m_items[];
   const CHolidayCache* m_holidayCache;

   string FindExactSymbolOnServer(const string requestedName) const
     {
      string reqUpper = requestedName;
      StringToUpper(reqUpper);
      
      int total = SymbolsTotal(false);
      for(int i = 0; i < total; i++)
        {
         string sym = SymbolName(i, false);
         string symUpper = sym;
         StringToUpper(symUpper);
         if(symUpper == reqUpper)
            return sym;
        }
      return "";
     }

   void AddIfValid(const string exactSym)
     {
      datetime expTime = (datetime)SymbolInfoInteger(exactSym, SYMBOL_EXPIRATION_TIME);
      if(expTime > 0 && expTime < TimeCurrent())
         return;

      SymbolSelect(exactSym, true);
      CSecurity* sec = CSecurityFactory::Create(exactSym, m_holidayCache);
      int sz = ArraySize(m_items);
      ArrayResize(m_items, sz + 1);
      m_items[sz] = sec;
      PrintFormat("[INIT] Добавлен инструмент: %s (Категория: %s)", sec.GetSymbol(), sec.GetCategory());
     }

public:
   CSecurityRepository() : m_holidayCache(NULL) {}

   ~CSecurityRepository()
     {
      Clear();
     }

   void SetHolidayCache(const CHolidayCache* cache)
     {
      m_holidayCache = cache;
     }

   void Clear()
     {
      for(int i = 0; i < ArraySize(m_items); i++)
         if(CheckPointer(m_items[i]) == POINTER_DYNAMIC)
            delete m_items[i];
      ArrayResize(m_items, 0);
     }

   int Count() const { return ArraySize(m_items); }
   CSecurity* Get(int index) const { return m_items[index]; }

   void LoadFromInput(const string symbolsCsv)
     {
      Clear();
      string trimmed = symbolsCsv;
      StringTrimLeft(trimmed);
      StringTrimRight(trimmed);

      if(trimmed == "*" || trimmed == "")
        {
         int mwCount = SymbolsTotal(true);
         for(int i = 0; i < mwCount; i++)
           {
            string sym = SymbolName(i, true);
            if(sym != "") AddIfValid(sym);
           }
         return;
        }

      string parts[];
      int count = StringSplit(trimmed, ',', parts);
      for(int i = 0; i < count; i++)
        {
         StringTrimLeft(parts[i]);
         StringTrimRight(parts[i]);
         if(parts[i] == "") continue;

         string exactSym = FindExactSymbolOnServer(parts[i]);
         if(exactSym != "")
            AddIfValid(exactSym);
         else
            PrintFormat("[ERROR] Инструмент '%s' не найден на сервере!", parts[i]);
        }
     }
  };

// Главный класс сервиса мониторинга
class CQuotesMonitorService
  {
private:
   CHolidayCache       m_holidayCache;
   CSecurityRepository m_repo;
   CJsonFileStorage    m_storage;
   int                 m_pollIntervalSec;
   int                 m_windowSec;
   int                 m_serverGmtOffset;

   bool ValidateConfig() const
     {
      if(m_pollIntervalSec <= 0 || m_windowSec <= 0)
        {
         Print("[ERROR] Неверные параметры: интервал опроса и окно должны быть > 0!");
         return false;
        }
      return true;
     }

public:
   CQuotesMonitorService(const string symbolsCsv, const string stateFile, const string holidaysFile, int pollSec, int winSec)
      : m_storage(stateFile), m_pollIntervalSec(pollSec), m_windowSec(winSec), m_serverGmtOffset(0)
     {
      if(ValidateConfig())
        {
         m_holidayCache.LoadFromCsv(holidaysFile);
         m_repo.SetHolidayCache(GetPointer(m_holidayCache));
         m_repo.LoadFromInput(symbolsCsv);
        }
     }

   void Run()
     {
      if(!ValidateConfig()) return;

      PrintFormat("[START] Сервис QuotesMonitor запущен (инструментов: %d, праздников в кэше: %d, опрос: %d сек, окно: %d сек).", 
                  m_repo.Count(), m_holidayCache.Count(), m_pollIntervalSec, m_windowSec);
      PrintFormat("[FILE] Путь к JSON: %s", m_storage.GetFullPath());

      Sleep(2000);
      m_serverGmtOffset = (int)(TimeTradeServer() - TimeGMT());

      while(!IsStopped())
        {
         bool isConnected = (bool)TerminalInfoInteger(TERMINAL_CONNECTED);
         datetime gmtNow  = TimeGMT();

         if(isConnected)
            m_serverGmtOffset = (int)(TimeTradeServer() - gmtNow);

         datetime currentSrvTime = gmtNow + m_serverGmtOffset;

         CMarketSnapshotDTO snapshot;
         snapshot.timestamp          = (long)gmtNow;
         snapshot.terminal_connected = isConnected;

         int total = m_repo.Count();
         for(int i = 0; i < total; i++)
           {
            CSecurityStatusDTO status = m_repo.Get(i).EvaluateStatus(currentSrvTime, isConnected, m_windowSec);
            snapshot.AddSecurity(status);
           }

         m_storage.SaveAtomic(snapshot.SerializeToJson());

         int steps = (m_pollIntervalSec * 1000) / 100;
         for(int s = 0; s < steps && !IsStopped(); s++)
            Sleep(100);
        }

      Print("[STOP] Сервис QuotesMonitor остановлен.");
     }
  };

void OnStart()
  {
   CQuotesMonitorService service(SymbolsInput, StateFileName, HolidaysFileName, PollIntervalSec, WindowSec);
   service.Run();
  }
