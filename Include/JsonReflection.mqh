#property strict

enum ENUM_JSON_FIELD_TYPE
  {
   JSON_T_STRING,
   JSON_T_BOOL,
   JSON_T_INT,
   JSON_T_LONG_NULLABLE,   // < 0 -> null
   JSON_T_DOUBLE_NULLABLE, // <= 0 -> null
   JSON_T_OBJECT_ARRAY     // Массив вложенных CJsonEntity
  };

class CJsonEntity; // Forward declaration

// Дескриптор одного поля сущности (Метаданные для рефлексии)
struct SJsonPropertyMeta
  {
   string               name;
   ENUM_JSON_FIELD_TYPE type;
   string               strVal;
   bool                 boolVal;
   long                 longVal;
   double               doubleVal;
   int                  precision;
   CJsonEntity*         objArray[];
  };

// Базовый класс любой рефлексируемой сущности
class CJsonEntity
  {
private:
   SJsonPropertyMeta m_meta[];

   string Indent(int spaces) const
     {
      string s = "";
      for(int i = 0; i < spaces; i++) s += " ";
      return s;
     }

protected:
   void ClearMeta()
     {
      ArrayResize(m_meta, 0);
     }

   // Регистрация метаданных полей при сериализации
   void RegString(const string name, const string val)
     {
      int idx = ArraySize(m_meta);
      ArrayResize(m_meta, idx + 1);
      m_meta[idx].name   = name;
      m_meta[idx].type   = JSON_T_STRING;
      m_meta[idx].strVal = val;
     }

   void RegBool(const string name, bool val)
     {
      int idx = ArraySize(m_meta);
      ArrayResize(m_meta, idx + 1);
      m_meta[idx].name    = name;
      m_meta[idx].type    = JSON_T_BOOL;
      m_meta[idx].boolVal = val;
     }

   void RegInt(const string name, int val)
     {
      int idx = ArraySize(m_meta);
      ArrayResize(m_meta, idx + 1);
      m_meta[idx].name    = name;
      m_meta[idx].type    = JSON_T_INT;
      m_meta[idx].longVal = val;
     }

   void RegNullableLong(const string name, long val)
     {
      int idx = ArraySize(m_meta);
      ArrayResize(m_meta, idx + 1);
      m_meta[idx].name    = name;
      m_meta[idx].type    = JSON_T_LONG_NULLABLE;
      m_meta[idx].longVal = val;
     }

   void RegNullableDouble(const string name, double val, int precision = 2)
     {
      int idx = ArraySize(m_meta);
      ArrayResize(m_meta, idx + 1);
      m_meta[idx].name      = name;
      m_meta[idx].type      = JSON_T_DOUBLE_NULLABLE;
      m_meta[idx].doubleVal = val;
      m_meta[idx].precision = precision;
     }

   template<typename T>
   void RegEntityArray(const string name, T &items[])
     {
      int idx = ArraySize(m_meta);
      ArrayResize(m_meta, idx + 1);
      m_meta[idx].name = name;
      m_meta[idx].type = JSON_T_OBJECT_ARRAY;

      int count = ArraySize(items);
      ArrayResize(m_meta[idx].objArray, count);
      for(int i = 0; i < count; i++)
         m_meta[idx].objArray[i] = GetPointer(items[i]);
     }

   // Виртуальный метод-схема: наследник декларирует свои поля через макросы
   virtual void ReflectSchema() = 0;

public:
   virtual ~CJsonEntity() {}

   // Универсальный рефлектор: превращает любую сущность в отформатированный JSON
   string SerializeToJson(int indentSpaces = 0)
     {
      ClearMeta();
      ReflectSchema(); // Считываем схему полей наследника

      string pad      = Indent(indentSpaces);
      string innerPad = Indent(indentSpaces + 2);
      int total       = ArraySize(m_meta);

      if(total == 0)
         return pad + "{}";

      string body = "";
      for(int i = 0; i < total; i++)
        {
         if(i > 0) body += ",\n";
         string key = "\"" + m_meta[i].name + "\": ";

         switch(m_meta[i].type)
           {
            case JSON_T_STRING:
               body += innerPad + key + "\"" + m_meta[i].strVal + "\"";
               break;
            case JSON_T_BOOL:
               body += innerPad + key + (m_meta[i].boolVal ? "true" : "false");
               break;
            case JSON_T_INT:
               body += innerPad + key + IntegerToString(m_meta[i].longVal);
               break;
            case JSON_T_LONG_NULLABLE:
               body += innerPad + key + ((m_meta[i].longVal >= 0) ? IntegerToString(m_meta[i].longVal) : "null");
               break;
            case JSON_T_DOUBLE_NULLABLE:
               body += innerPad + key + ((m_meta[i].doubleVal > 0.0) ? DoubleToString(m_meta[i].doubleVal, m_meta[i].precision) : "null");
               break;
            case JSON_T_OBJECT_ARRAY:
              {
               int arrCount = ArraySize(m_meta[i].objArray);
               if(arrCount == 0)
                 {
                  body += innerPad + key + "[]";
                 }
               else
                 {
                  string arrStr = "";
                  for(int j = 0; j < arrCount; j++)
                    {
                     if(j > 0) arrStr += ",\n";
                     arrStr += m_meta[i].objArray[j].SerializeToJson(indentSpaces + 4);
                    }
                  body += innerPad + key + "[\n" + arrStr + "\n" + innerPad + "]";
                 }
               break;
              }
           }
        }

      return pad + "{\n" + body + "\n" + pad + "}";
     }
  };

// === Декларативные макросы для описания схемы сущности ===
#define BEGIN_JSON_SCHEMA()             protected: virtual void ReflectSchema() override {
#define JSON_PROP_STR(prop)             RegString(#prop, prop);
#define JSON_PROP_BOOL(prop)            RegBool(#prop, prop);
#define JSON_PROP_INT(prop)             RegInt(#prop, prop);
#define JSON_PROP_NULLABLE_LONG(prop)   RegNullableLong(#prop, prop);
#define JSON_PROP_NULLABLE_DBL(prop, p) RegNullableDouble(#prop, prop, p);
#define JSON_PROP_ARRAY(prop)           RegEntityArray(#prop, prop);
#define JSON_PROP_DYNAMIC_ARRAY(keyName, prop) RegEntityArray(keyName, prop);
#define END_JSON_SCHEMA()               }
