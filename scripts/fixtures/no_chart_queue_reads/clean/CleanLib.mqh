// Clean fixture library for scripts/test_no_chart_queue_reads.cjs: a class with a constructor, inline methods, an
// out-of-line method and a function-like #define, all calling only builtins classified pure.
// scripts/test_no_chart_queue_reads_mutations.cjs swaps the /*MUT:...*/ marker below for code; here it is a comment.
#ifndef CLEAN_LIB_MQH
#define CLEAN_LIB_MQH

#define CLEAN_CLAMP(v,lo,hi) MathMin(MathMax((v),(lo)),(hi))

class CCleanBook
  {
private:
   double            m_last;
   double            m_pl;
   double            m_equity;
public:
                     CCleanBook(void) : m_last(0.0),m_pl(0.0),m_equity(0.0) {}
   void              Step(const double price);
   void              Book(const double pl)      { m_pl+=pl; }
   void              Mark(const double equity)  { m_equity=CLEAN_CLAMP(equity,0.0,1.0e12); }
   void              Reset(void)                { m_last=0.0; m_pl=0.0; }
   double            Last(void) const           { return(m_last); }
  };

void CCleanBook::Step(const double price)
  {
   /*MUT:method*/
   if(MathIsValidNumber(price) && price>0.0) m_last=NormalizeDouble(price,8);
  }

#endif
