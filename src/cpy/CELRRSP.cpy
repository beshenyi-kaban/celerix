      ******************************************************************
      * CELRRSP - Response codes (pacs.002 status / reject reason).
      * Per ISO 20022 ExternalPaymentTransactionStatus1Code.
      ******************************************************************
       01  CELR-RSP-CODES.
           05  CELR-STS-ACSC          PIC X(4) VALUE 'ACSC'.
           05  CELR-STS-ACSP          PIC X(4) VALUE 'ACSP'.
           05  CELR-STS-RJCT          PIC X(4) VALUE 'RJCT'.
           05  CELR-STS-PDNG          PIC X(4) VALUE 'PDNG'.

       01  CELR-RSN-CODES.
      *    AC01 = Incorrect account number / closed
      *    AC04 = Closed account
      *    AC06 = Blocked account
      *    AM04 = Insufficient funds
      *    AM05 = Duplication
      *    DUPL = Duplicate payment (idempotency)
      *    FF01 = Invalid file format
      *    NARR = Narrative
      *    BE04 = Missing creditor address (not used domestic)
      *    AGNT = Incorrect agent
           05  CELR-RSN-AC01          PIC X(4) VALUE 'AC01'.
           05  CELR-RSN-AC04          PIC X(4) VALUE 'AC04'.
           05  CELR-RSN-AC06          PIC X(4) VALUE 'AC06'.
           05  CELR-RSN-AM04          PIC X(4) VALUE 'AM04'.
           05  CELR-RSN-AM05          PIC X(4) VALUE 'AM05'.
           05  CELR-RSN-DUPL          PIC X(4) VALUE 'DUPL'.
           05  CELR-RSN-FF01          PIC X(4) VALUE 'FF01'.
           05  CELR-RSN-AGNT          PIC X(4) VALUE 'AGNT'.
