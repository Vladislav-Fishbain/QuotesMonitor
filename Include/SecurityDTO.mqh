#property strict
#include "JsonReflection.mqh"

// 1. Сущность одного инструмента
class CSecurityStatusDTO : public CJsonEntity
  {
public:
   string category; // Служебное поле для группировки (не входит в JSON_SCHEMA)
   string symbol;
   bool   session_open;
   long   idle_sec;
   double avg_interval_sec;

   CSecurityStatusDTO()
     {
      category         = "Other";
      symbol           = "";
      session_open     = false;
      idle_sec         = -1;
      avg_interval_sec = -1.0;
     }

   // Декларативная рефлексия полей в JSON
   BEGIN_JSON_SCHEMA()
      JSON_PROP_STR(symbol)
      JSON_PROP_BOOL(session_open)
      JSON_PROP_NULLABLE_LONG(idle_sec)
      JSON_PROP_NULLABLE_DBL(avg_interval_sec, 2)
   END_JSON_SCHEMA()
  };

// 2. Сущность группы категорий (динамический ключ "Forex": [ ... ])
class CSecurityGroupDTO : public CJsonEntity
  {
public:
   string             categoryName;
   CSecurityStatusDTO items[];

   CSecurityGroupDTO()
     {
      categoryName = "Other";
      ArrayResize(items, 0);
     }

   void AddItem(const CSecurityStatusDTO &item)
     {
      int sz = ArraySize(items);
      ArrayResize(items, sz + 1);
      items[sz] = item;
     }

   // Рефлексия с динамическим именем ключа категории ("Forex", "Metals", "Nasdaq" и т.д.)
   BEGIN_JSON_SCHEMA()
      JSON_PROP_DYNAMIC_ARRAY(categoryName, items)
   END_JSON_SCHEMA()
  };

// 3. Корневая сущность снимка рынка
class CMarketSnapshotDTO : public CJsonEntity
  {
private:
   int FindGroupIndex(const string catName) const
     {
      int total = ArraySize(securities);
      for(int i = 0; i < total; i++)
         if(securities[i].categoryName == catName)
            return i;
      return -1;
     }

public:
   long              timestamp;
   bool              terminal_connected;
   CSecurityGroupDTO securities[];

   CMarketSnapshotDTO()
     {
      timestamp          = 0;
      terminal_connected = false;
      ArrayResize(securities, 0);
     }

   void AddSecurity(const CSecurityStatusDTO &item)
     {
      int idx = FindGroupIndex(item.category);
      if(idx == -1)
        {
         idx = ArraySize(securities);
         ArrayResize(securities, idx + 1);
         securities[idx].categoryName = item.category;
        }
      securities[idx].AddItem(item);
     }

   // Декларативная рефлексия корневого объекта
   BEGIN_JSON_SCHEMA()
      JSON_PROP_NULLABLE_LONG(timestamp)
      JSON_PROP_BOOL(terminal_connected)
      JSON_PROP_ARRAY(securities)
   END_JSON_SCHEMA()
  };
