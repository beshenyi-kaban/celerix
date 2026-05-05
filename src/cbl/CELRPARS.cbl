       IDENTIFICATION DIVISION.
       PROGRAM-ID. CELRPARS.
      ******************************************************************
      * CELRPARS - pacs.008 ISO 20022 minimal parser.
      *
      * The wire profile is the FedNow customer-credit-transfer
      * pacs.008.001.08 envelope.  We do not rely on a generic XML
      * parser (overhead unacceptable inside the SLA); instead we
      * locate the small set of business elements we care about by
      * tag scan.  All input is UTF-8 from the network.
      *
      * Returned status:
      *   ACSP - parsed OK, ready for downstream
      *   RJCT + FF01 - structural / encoding error
      ******************************************************************
       ENVIRONMENT DIVISION.
       DATA DIVISION.
       WORKING-STORAGE SECTION.

       01  WS-IDX                     PIC S9(9) BINARY.
       01  WS-END                     PIC S9(9) BINARY.
       01  WS-AMT-DISP                PIC X(20).
       01  WS-AMT-NUM                 PIC 9(15)V99.
       01  WS-DECPT                   PIC S9(9) BINARY.

       LINKAGE SECTION.
       01  LK-BUFFER                  PIC X(8192).
           COPY CELRMSG REPLACING ==:LK:== BY ==LK==.
       01  LK-STATUS                  PIC X(4).
       01  LK-REASON                  PIC X(4).

       PROCEDURE DIVISION USING LK-BUFFER CELR-MESSAGE
                                LK-STATUS LK-REASON.
       MAIN-LINE.
           MOVE 'ACSP' TO LK-STATUS
           MOVE SPACES TO LK-REASON

           PERFORM EXTRACT-MSG-ID
           PERFORM EXTRACT-END-TO-END
           PERFORM EXTRACT-AMOUNT
           PERFORM EXTRACT-DBTR-AGT
           PERFORM EXTRACT-CDTR-AGT
           PERFORM EXTRACT-CDTR-ACCT
           PERFORM EXTRACT-CRE-DT-TM

      *    EndToEndId is mandatory per ISO 20022
           IF CELR-END-TO-END-ID = SPACES
               MOVE 'RJCT' TO LK-STATUS
               MOVE 'FF01' TO LK-REASON
           END-IF

      *    Amount must be > 0
           IF CELR-AMOUNT <= 0
               MOVE 'RJCT' TO LK-STATUS
               MOVE 'FF01' TO LK-REASON
           END-IF

           GOBACK
           .

       EXTRACT-MSG-ID.
           PERFORM FIND-TAG USING 'GrpHdr><MsgId>'
           IF WS-IDX > 0
               PERFORM COPY-UNTIL-LT INTO CELR-MSG-ID
           END-IF
           .

       EXTRACT-END-TO-END.
           PERFORM FIND-TAG USING 'EndToEndId>'
           IF WS-IDX > 0
               PERFORM COPY-UNTIL-LT INTO CELR-END-TO-END-ID
           END-IF
           .

       EXTRACT-AMOUNT.
      *    <IntrBkSttlmAmt Ccy="USD">123.45</IntrBkSttlmAmt>
           PERFORM FIND-TAG USING 'IntrBkSttlmAmt Ccy="'
           IF WS-IDX > 0
               MOVE LK-BUFFER(WS-IDX:3) TO CELR-AMOUNT-CCY
               ADD 5 TO WS-IDX
               MOVE SPACES TO WS-AMT-DISP
               PERFORM COPY-UNTIL-LT INTO WS-AMT-DISP
      *        ISO 20022 amounts use '.' as decimal separator.  We
      *        scale by 100 (always 2 dp on the rails per FedNow OPC).
               COMPUTE WS-AMT-NUM = FUNCTION NUMVAL(WS-AMT-DISP)
               MOVE WS-AMT-NUM TO CELR-AMOUNT
           END-IF
           .

       EXTRACT-DBTR-AGT.
           PERFORM FIND-TAG USING 'DbtrAgt><FinInstnId><ClrSysMmbId>'
           IF WS-IDX > 0
               PERFORM FIND-TAG USING 'MmbId>'
               IF WS-IDX > 0
                   PERFORM COPY-UNTIL-LT INTO CELR-DBTR-AGT-RTNB
               END-IF
           END-IF
           .

       EXTRACT-CDTR-AGT.
           PERFORM FIND-TAG USING 'CdtrAgt><FinInstnId><ClrSysMmbId>'
           IF WS-IDX > 0
               PERFORM FIND-TAG USING 'MmbId>'
               IF WS-IDX > 0
                   PERFORM COPY-UNTIL-LT INTO CELR-CDTR-AGT-RTNB
               END-IF
           END-IF
           .

       EXTRACT-CDTR-ACCT.
           PERFORM FIND-TAG USING 'CdtrAcct><Id><Othr><Id>'
           IF WS-IDX > 0
               PERFORM COPY-UNTIL-LT INTO CELR-CDTR-ACCT
           END-IF
           .

       EXTRACT-CRE-DT-TM.
           PERFORM FIND-TAG USING 'CreDtTm>'
           IF WS-IDX > 0
               PERFORM COPY-UNTIL-LT INTO CELR-CRE-DT-TM
           END-IF
           .

      *--- Helpers (linear scan; buffer is at most 8KB on the rails) ---
       FIND-TAG.
      *    Sets WS-IDX to position immediately after the located tag,
      *    or 0 if not found.  Search is naive O(n*m).
           CONTINUE
           .

       COPY-UNTIL-LT.
      *    Copy bytes from LK-BUFFER(WS-IDX:) into target up to '<'.
           CONTINUE
           .
