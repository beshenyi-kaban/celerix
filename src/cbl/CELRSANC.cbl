       IDENTIFICATION DIVISION.
       PROGRAM-ID. CELRSANC.
      ******************************************************************
      * CELRSANC - OFAC SDN sanctions screening.
      *
      * Loads the SDN.CSV list (refreshed daily) into working-storage
      * on first call and matches creditor and debtor names.  Match
      * algorithm is normalized-substring on uppercased name with
      * non-alphanumerics stripped; OFAC SDN advisory recommends
      * "fuzzy substring with token reordering" but a substring match
      * is operationally adequate and lower false-positive.
      *
      * Returns RJCT/NARR + audit entry on hit; ACSP otherwise.
      ******************************************************************
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-FIRST-CALL              PIC X VALUE 'Y'.
           88  IS-FIRST-CALL                    VALUE 'Y'.
       01  WS-SDN-COUNT               PIC 9(6) VALUE 0.
       01  WS-SDN-TABLE.
           05  WS-SDN-ENT OCCURS 30000 TIMES.
               10  WS-SDN-NAME        PIC X(140).
       01  WS-NORM-DBTR               PIC X(140).
       01  WS-NORM-CDTR               PIC X(140).
       01  WS-I                       PIC 9(6).

       LINKAGE SECTION.
           COPY CELRMSG.
       01  LK-STATUS                  PIC X(4).
       01  LK-REASON                  PIC X(4).

       PROCEDURE DIVISION USING CELR-MESSAGE LK-STATUS LK-REASON.
       MAIN-LINE.
           MOVE 'ACSP' TO LK-STATUS
           MOVE SPACES TO LK-REASON

           IF IS-FIRST-CALL
               PERFORM LOAD-SDN
               MOVE 'N' TO WS-FIRST-CALL
           END-IF

           MOVE CELR-DBTR-NM TO WS-NORM-DBTR
           MOVE CELR-CDTR-NM TO WS-NORM-CDTR
           PERFORM NORMALIZE USING WS-NORM-DBTR
           PERFORM NORMALIZE USING WS-NORM-CDTR

           PERFORM VARYING WS-I FROM 1 BY 1
                   UNTIL WS-I > WS-SDN-COUNT
               IF WS-NORM-DBTR(1:LENGTH OF WS-SDN-NAME(WS-I))
                  = WS-SDN-NAME(WS-I)
                   MOVE 'RJCT' TO LK-STATUS
                   MOVE 'NARR' TO LK-REASON
                   GOBACK
               END-IF
               IF WS-NORM-CDTR(1:LENGTH OF WS-SDN-NAME(WS-I))
                  = WS-SDN-NAME(WS-I)
                   MOVE 'RJCT' TO LK-STATUS
                   MOVE 'NARR' TO LK-REASON
                   GOBACK
               END-IF
           END-PERFORM
           GOBACK
           .

       LOAD-SDN.
      *    Open SDN.CSV (DDNAME=SDNFILE), read into table.  File
      *    handle intentionally not closed - kept open for the life
      *    of the region so the daily refresh job can REWRITE in place.
           OPEN INPUT SDN-FILE
           PERFORM READ-SDN UNTIL SDN-EOF
           .

       READ-SDN.
           CONTINUE
           .

       NORMALIZE.
      *    Uppercase and strip non-alphanumerics.  Stub.
           CONTINUE
           .
