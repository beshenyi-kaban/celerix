       IDENTIFICATION DIVISION.
       PROGRAM-ID. CELRMAIN.
       AUTHOR. CELERIX-TEAM.
      ******************************************************************
      * CELRMAIN - Instant-payment dispatcher.
      *
      * Reads inbound MQ queue CELR.IN.PACS008, parses, validates,
      * routes, posts, and writes pacs.002 response onto CELR.OUT.PACS002
      * within the network SLA (target <5s, hard cap 20s per FedNow OPC).
      *
      * Runs as a CICS pseudo-conversational task (TRANID=CELR) when
      * driven online; can also be driven by JCL using CELRDRV step.
      ******************************************************************
       ENVIRONMENT DIVISION.
       DATA DIVISION.
       WORKING-STORAGE SECTION.

       01  WS-MQ-HANDLES.
           05  WS-HCONN               PIC S9(9) BINARY.
           05  WS-HOBJ-IN             PIC S9(9) BINARY.
           05  WS-HOBJ-OUT            PIC S9(9) BINARY.
           05  WS-COMP-CODE           PIC S9(9) BINARY.
           05  WS-REASON              PIC S9(9) BINARY.

       01  WS-BUFFER                  PIC X(8192).
       01  WS-BUFFER-LEN              PIC S9(9) BINARY VALUE 8192.

       01  WS-PROCESS-RC              PIC 9(2) VALUE 0.
           88  WS-RC-OK                          VALUE 0.
           88  WS-RC-REJECT                      VALUE 4.
           88  WS-RC-RETRY                       VALUE 8.
           88  WS-RC-FATAL                       VALUE 12.

       01  WS-RESPONSE-STS            PIC X(4).
       01  WS-REJECT-RSN              PIC X(4).

       01  WS-NOW                     PIC X(25).
       01  WS-START-TS                PIC X(25).

       01  WS-MSG-COUNT               PIC 9(9) VALUE 0.

           COPY CELRMSG.
           COPY CELRRSP.
           COPY CELRPART.

       PROCEDURE DIVISION.
       MAIN-LINE.
           PERFORM INIT-MQ
           MOVE FUNCTION CURRENT-DATE TO WS-START-TS

           PERFORM UNTIL WS-RC-FATAL
               PERFORM READ-INBOUND
               IF WS-RC-OK OR WS-RC-REJECT
                   PERFORM PROCESS-MESSAGE
                   PERFORM BUILD-RESPONSE
                   PERFORM WRITE-OUTBOUND
                   ADD 1 TO WS-MSG-COUNT
               END-IF
           END-PERFORM

           PERFORM TERM-MQ
           GOBACK
           .

       INIT-MQ.
      *    Connect to default queue manager and open queues.
      *    Hard-coded names; override via CICS TS PARM if needed.
           CALL 'MQCONN' USING 'CELRQMGR' WS-HCONN
                               WS-COMP-CODE WS-REASON
           CALL 'CELRMQO' USING 'CELR.IN.PACS008' WS-HOBJ-IN
           CALL 'CELRMQO' USING 'CELR.OUT.PACS002' WS-HOBJ-OUT
           .

       TERM-MQ.
           CALL 'MQDISC' USING WS-HCONN WS-COMP-CODE WS-REASON
           .

       READ-INBOUND.
           MOVE SPACES TO WS-BUFFER
           CALL 'CELRMQG' USING WS-HCONN WS-HOBJ-IN
                                WS-BUFFER WS-BUFFER-LEN
                                WS-COMP-CODE
           IF WS-COMP-CODE NOT = 0
               SET WS-RC-RETRY TO TRUE
           ELSE
               SET WS-RC-OK TO TRUE
           END-IF
           .

       PROCESS-MESSAGE.
           INITIALIZE CELR-MESSAGE
           MOVE FUNCTION CURRENT-DATE TO WS-NOW

      *    Step 1: parse XML
           CALL 'CELRPARS' USING WS-BUFFER CELR-MESSAGE
                                 WS-RESPONSE-STS WS-REJECT-RSN
           IF WS-RESPONSE-STS = CELR-STS-RJCT
               SET WS-RC-REJECT TO TRUE
               EXIT PARAGRAPH
           END-IF

      *    Step 2: idempotency check
           CALL 'CELRDUP' USING CELR-MESSAGE WS-RESPONSE-STS
                                WS-REJECT-RSN
           IF WS-RESPONSE-STS = CELR-STS-RJCT
               SET WS-RC-REJECT TO TRUE
               EXIT PARAGRAPH
           END-IF

      *    Step 3: routing - validate creditor agent
           CALL 'CELRROUT' USING CELR-MESSAGE WS-RESPONSE-STS
                                  WS-REJECT-RSN
           IF WS-RESPONSE-STS = CELR-STS-RJCT
               SET WS-RC-REJECT TO TRUE
               EXIT PARAGRAPH
           END-IF

      *    Step 4: limits
           CALL 'CELRLIMS' USING CELR-MESSAGE WS-RESPONSE-STS
                                  WS-REJECT-RSN
           IF WS-RESPONSE-STS = CELR-STS-RJCT
               SET WS-RC-REJECT TO TRUE
               EXIT PARAGRAPH
           END-IF

      *    Step 5: sanctions
           CALL 'CELRSANC' USING CELR-MESSAGE WS-RESPONSE-STS
                                  WS-REJECT-RSN
           IF WS-RESPONSE-STS = CELR-STS-RJCT
               SET WS-RC-REJECT TO TRUE
               EXIT PARAGRAPH
           END-IF

      *    Step 6: liquidity & settlement-account post
           CALL 'CELRLIQ' USING CELR-MESSAGE WS-RESPONSE-STS
                                 WS-REJECT-RSN

           IF WS-RESPONSE-STS = CELR-STS-ACSC
      *        Settled - post to GL
               CALL 'CELRGL' USING CELR-MESSAGE
               SET WS-RC-OK TO TRUE
           ELSE
               SET WS-RC-REJECT TO TRUE
           END-IF

      *    Audit (always)
           CALL 'CELRAUDT' USING CELR-MESSAGE WS-RESPONSE-STS
                                  WS-REJECT-RSN
           .

       BUILD-RESPONSE.
           CALL 'CELRBLDR' USING CELR-MESSAGE WS-RESPONSE-STS
                                  WS-REJECT-RSN WS-BUFFER
           .

       WRITE-OUTBOUND.
           CALL 'CELRMQP' USING WS-HCONN WS-HOBJ-OUT
                                 WS-BUFFER WS-BUFFER-LEN
                                 WS-COMP-CODE
           .
