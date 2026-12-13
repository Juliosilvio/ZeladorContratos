//+------------------------------------------------------------------+
//|                                             ZeladorContratos.mq5 |
//|                                                 Julio Campanhola |
//|                                             https://www.mql5.com |
//+------------------------------------------------------------------+
#property copyright "Julio Campanhola"
#property link      "https://www.mql5.com"
#property version   "1.01"
#property description "Mantém na Observação do Mercado só os contratos futuros vivos das raízes escolhidas."
#property description "Vivo entra, vencido sai. Não julga liquidez. Contínuos (WIN$, WDO$) não são tocados."
#property service

//--- entradas
input string InpRaizes    = "DI1,OC1,FRC,WDO,WIN"; // Raízes (separadas por vírgula)
input int    InpHora      = 9;                     // Hora da varredura diária (horário do servidor)

//--- estado
string g_raizes[];
const string MESES = "FGHJKMNQUVXZ";

//+------------------------------------------------------------------+
//| Lê a lista de raízes do input                                    |
//+------------------------------------------------------------------+
bool CarregarRaizes()
  {
   string partes[];
   int n = StringSplit(InpRaizes, ',', partes);
   ArrayResize(g_raizes, 0);
   for(int i = 0; i < n; i++)
     {
      string r = partes[i];
      StringTrimLeft(r);
      StringTrimRight(r);
      StringToUpper(r);
      if(r == "")
         continue;
      int k = ArraySize(g_raizes);
      ArrayResize(g_raizes, k + 1);
      g_raizes[k] = r;
     }
   return(ArraySize(g_raizes) > 0);
  }

//+------------------------------------------------------------------+
//| Nome no formato RAIZ + mês (F..Z) + ano 2 dígitos? Ex.: DI1F27   |
//| WIN$, WDO$ e afins ficam de fora pelo formato.                   |
//+------------------------------------------------------------------+
bool EhContrato(const string nome)
  {
   for(int i = 0; i < ArraySize(g_raizes); i++)
     {
      string r  = g_raizes[i];
      int    lr = StringLen(r);
      if(StringLen(nome) != lr + 3)
         continue;
      if(StringSubstr(nome, 0, lr) != r)
         continue;
      if(StringFind(MESES, StringSubstr(nome, lr, 1)) < 0)
         continue;
      ushort d1 = StringGetCharacter(nome, lr + 1);
      ushort d2 = StringGetCharacter(nome, lr + 2);
      if(d1 < '0' || d1 > '9' || d2 < '0' || d2 > '9')
         continue;
      return(true);
     }
   return(false);
  }

//+------------------------------------------------------------------+
//| Vencido? Usa a data de expiração da corretora; se não houver,     |
//| cai no mês/ano do próprio código do contrato.                    |
//+------------------------------------------------------------------+
bool Vencido(const string nome, const datetime agora)
  {
   datetime exp = (datetime)SymbolInfoInteger(nome, SYMBOL_EXPIRATION_TIME);
   if(exp > 0)
      return(exp < agora);

   int lr  = StringLen(nome) - 3;
   int mes = StringFind(MESES, StringSubstr(nome, lr, 1)) + 1;
   int ano = 2000 + (int)StringToInteger(StringSubstr(nome, lr + 1, 2));
   MqlDateTime t;
   TimeToStruct(agora, t);
   return(ano * 12 + mes < t.year * 12 + t.mon);
  }

//+------------------------------------------------------------------+
//| Põe ou tira da grade                                             |
//+------------------------------------------------------------------+
void Ajustar(const string nome, const bool naGrade, const bool vencido,
             int &add, int &rem, int &falhas)
  {
   if(!vencido && !naGrade)
     {
      if(SymbolSelect(nome, true))
        {
         add++;
         Print("+ entrou na grade: ", nome);
        }
      else
        {
         falhas++;
         PrintFormat("! não consegui adicionar %s (erro %d)", nome, GetLastError());
        }
     }
   else
      if(vencido && naGrade)
        {
         if(SymbolSelect(nome, false))
           {
            rem++;
            Print("- vencido, saiu da grade: ", nome);
           }
         else
           {
            falhas++;
            PrintFormat("! não consegui remover %s (gráfico aberto ou posição?) erro %d",
                        nome, GetLastError());
           }
        }
  }

//+------------------------------------------------------------------+
//| Uma varredura completa                                           |
//+------------------------------------------------------------------+
void Varrer(const bool primeira)
  {
   datetime agora = TimeTradeServer();
   if(agora <= 0)
      return;                                   // ainda sem conexão

   int add = 0, rem = 0, falhas = 0, vivos = 0;

   //--- 1) todos os contratos que a corretora oferece
   int total = SymbolsTotal(false);
   for(int i = 0; i < total && !IsStopped(); i++)
     {
      string nome = SymbolName(i, false);
      if(!EhContrato(nome))
         continue;
      bool venc    = Vencido(nome, agora);
      bool naGrade = (bool)SymbolInfoInteger(nome, SYMBOL_SELECT);
      if(!venc)
         vivos++;
      Ajustar(nome, naGrade, venc, add, rem, falhas);
     }

   //--- 2) vencidos que sobraram só na grade (sumiram do servidor)
   for(int i = SymbolsTotal(true) - 1; i >= 0 && !IsStopped(); i--)
     {
      string nome = SymbolName(i, true);
      if(!EhContrato(nome))
         continue;
      if(Vencido(nome, agora))
         Ajustar(nome, true, true, add, rem, falhas);
     }

   if(primeira || add > 0 || rem > 0 || falhas > 0)
      PrintFormat("Zelador: %d contratos vivos · +%d entraram · -%d saíram · %d falhas",
                  vivos, add, rem, falhas);
  }

//+------------------------------------------------------------------+
//| Service                                                          |
//+------------------------------------------------------------------+
void OnStart()
  {
   if(!CarregarRaizes())
     {
      Print("Zelador: nenhuma raiz válida em InpRaizes. Parando.");
      return;
     }
   int hora = (int)MathMax(0, MathMin(23, InpHora));
   PrintFormat("Zelador iniciado · raízes: %s · varredura diária às %02d:00", InpRaizes, hora);

   int ultimoDia = 0;                            // AAAAMMDD da última varredura
   while(!IsStopped())
     {
      datetime agora = TimeTradeServer();
      if(agora > 0)
        {
         MqlDateTime t;
         TimeToStruct(agora, t);
         int hoje = t.year * 10000 + t.mon * 100 + t.day;
         if(hoje != ultimoDia && t.hour >= hora)
           {
            Varrer(true);                        // uma vez por dia
            ultimoDia = hoje;
           }
        }
      for(int s = 0; s < 30 && !IsStopped(); s++)   // confere o relógio a cada 30 s
         Sleep(1000);
     }
   Print("Zelador parado.");
  }
//+------------------------------------------------------------------+
