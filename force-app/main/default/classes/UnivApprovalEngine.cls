public without sharing class UnivApprovalEngine {

    // ---------------------------------------------------------
    // 1. NEW: Just create the token (No Email sent yet)
    // Called by addApprover during injection
    // ---------------------------------------------------------
    public static void createTokenOnly(Id recordId, String email) {
        System.debug('🚀 [START] createTokenOnly');
        
        // Generate unique Token
        String token = EncodingUtil.convertToHex(Crypto.generateAesKey(128));
        
        Approval_Token__c newToken = new Approval_Token__c(
            Token__c = token,
            Target_Record_ID__c = recordId,
            Approver_Email__c = email,
            Status__c = 'Pending',
            Expiration__c = DateTime.now().addDays(7) // Valid for 7 days
        );
        insert newToken;
        
        System.debug('✅ Token created (Pending) for ' + email + ' ID: ' + newToken.Id);
    }

    // ---------------------------------------------------------
    // 2. NEW: Find the pending token and send the email
    // Called by approvProcessAction when it is the user's turn
    // ---------------------------------------------------------
    public static void sendEmailForPendingStep(Id recordId, String email) {
        System.debug('🚀 [START] sendEmailForPendingStep');
        
        // Find the specific token waiting for this user on this record
        List<Approval_Token__c> tokens = [SELECT Token__c FROM Approval_Token__c 
                                          WHERE Target_Record_ID__c = :recordId 
                                          AND Approver_Email__c = :email 
                                          AND Status__c = 'Pending' 
                                          LIMIT 1];
        
        if (!tokens.isEmpty()) {
            System.debug('📧 Found pending token. Sending email now...');
            sendExternalApprovalEmail(email, tokens[0].Token__c, recordId);
        } else {
            System.debug('⚠️ No pending token found for ' + email + ' on record ' + recordId);
            // Optional: You could call createTokenOnly here if you wanted a fail-safe, 
            // but usually it's better to debug why the token wasn't created in addApprover.
        }
    }

    // ---------------------------------------------------------
    // 3. PRIVATE: Helper to construct and send the email
    // ---------------------------------------------------------
    private static void sendExternalApprovalEmail(String email, String token, Id recordId) {
        System.debug('🚀 [START] sendExternalApprovalEmail');
        
        // 1. Get Object Label (e.g. "Demande d'achat", "Facture")
        String objectLabel = recordId.getSObjectType().getDescribe().getLabel();
        
        // 2. Try to get Record Name (e.g. "DA-2024-001")
        String recordName = '';
        try {
            String apiName = recordId.getSObjectType().getDescribe().getName();
            SObject rec = Database.query('SELECT Name FROM ' + apiName + ' WHERE Id = :recordId LIMIT 1');
            recordName = (String)rec.get('Name');
        } catch(Exception e) {
            recordName = recordId; // Fallback
        }

        // 3. Prepare Links (hard-coded site domain as requested)
        String baseUrl = 'https://orgfarm-736a1673ca-dev-ed.develop.my.site.com';
        String siteUrl = baseUrl + '/approvals?token=' + EncodingUtil.urlEncode(token, 'UTF-8');
        String logoUrl = baseUrl + '/approvals/resource/atlantalogo';

        // 4. Construct HTML Body using AtlantaSanad Template
        String htmlBody = '<!DOCTYPE html><html><head><meta charset="UTF-8" />' +
            '<style>' +
            'body { margin:0; padding:0; font-family: Arial, sans-serif; background-color:#f5f7fa; color:#333; }' +
            '.header { background:#2f4a92; color:#fff; padding:20px 30px; border-bottom: 4px solid #d21f2b; }' +
            '.container { padding:30px; background:#fff; max-width: 600px; margin: auto; border-radius:0 0 8px 8px; box-shadow: 0 2px 10px rgba(0,0,0,0.05); }' +
            '.box { background:#f8f9fa; border-radius:8px; padding:20px; border: 1px solid #e0e6ed; margin: 20px 0; }' +
            '.row { padding:8px 0; border-bottom: 1px solid #e9ecef; font-size: 14px; }' +
            '.row:last-child { border-bottom: none; }' +
            '.label { width:40%; font-weight:bold; color:#2f4a92; display:inline-block; vertical-align:top; }' +
            '.value { width:55%; display:inline-block; color:#333; }' +
            '.btn-container { text-align: center; margin: 35px 0; }' +
            '.btn { padding:15px 40px; border-radius:50px; color:#ffffff !important; text-decoration:none; display:inline-block; font-weight:bold; font-size: 16px; background:#2f4a92; box-shadow: 0 4px 6px rgba(47, 74, 146, 0.3); transition: background 0.3s; }' +
            '.btn:hover { background:#1e3a75; }' +
            '.footer { font-size:12px; color:#999; margin-top:30px; line-height: 1.6; text-align:center; border-top:1px solid #eee; padding-top:20px; }' +
            '</style></head><body>' +
            
            // HEADER
            '<div class="header">' +
            '  <table width="100%"><tr>' +
            '    <td style="vertical-align:middle;">' +
            '       <span style="font-size:20px; font-weight:bold;">Demande d’approbation</span><br/>' +
            '       <span style="font-size:13px; opacity:0.9;">Processus de validation • ' + objectLabel + '</span>' +
            '    </td>' +
            '    <td align="right" style="vertical-align:middle;">' +
            '       <div style="background:#fff; padding:5px 10px; border-radius:6px; display:inline-block;">' +
            '         <img src="' + logoUrl + '" alt="AtlantaSanad Assurance" height="45" style="display:block;" />' +
            '       </div>' +
            '    </td>' +
            '  </tr></table>' +
            '</div>' +
            
            // CONTENT CONTAINER
            '<div class="container">' +
            '  <p style="font-size:16px;">Bonjour,</p>' +
            '  <p style="line-height:1.5;">Dans le cadre des processus de gouvernance d’<strong>AtlantaSanad Assurance</strong>, une demande d’approbation concernant l\'objet <strong>"' + objectLabel + '"</strong> nécessite votre intervention.</p>' +
            
            // DETAILS BOX
            '  <div class="box">' +
            '    <h3 style="color:#2f4a92; margin-top:0; border-bottom:2px solid #d21f2b; display:inline-block; padding-bottom:5px; font-size:15px;">Détails du dossier</h3>' +
            '    <div style="margin-top:10px;">' +
            '       <div class="row"><span class="label">Type d\'objet</span><span class="value">' + objectLabel + '</span></div>' +
            '       <div class="row"><span class="label">Référence Dossier</span><span class="value">' + recordName + '</span></div>' +
            '    </div>' +
            '  </div>' +
            
            // CALL TO ACTION
            '  <p style="margin-top:25px; text-align:center; font-weight:bold; color:#333;">Veuillez accéder à la plateforme pour valider ou rejeter :</p>' +
            '  <div class="btn-container">' +
            '    <a href="' + siteUrl + '" class="btn">Accéder à la demande</a>' +
            '  </div>' +
            
            // FOOTER
            '  <div class="footer">' +
            '    Ce message est généré automatiquement par le système d’information.<br/>' +
            '    Merci de ne pas répondre à cet email.<br/><br/>' +
            '    <strong>AtlantaSanad Assurance</strong>' +
            '  </div>' +
            '</div></body></html>';

            System.debug(htmlBody);

        Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
        mail.setToAddresses(new String[] { email });
        mail.setSubject('Action Requise : Approbation pour ' + objectLabel + ' - ' + recordName);
        mail.setHtmlBody(htmlBody);

        try {
            Messaging.sendEmail(new Messaging.SingleEmailMessage[] { mail });
            System.debug('✅ Email sent successfully to ' + email);
        } catch (Exception e) {
            System.debug('❌ Error sending email: ' + e.getMessage());
        }
    }

    // ---------------------------------------------------------
    // 4. EXISTING: Create + Email (Legacy / All-in-one)
    // Kept for backward compatibility if called elsewhere
    // ---------------------------------------------------------
    public static void createExternalApproval(Id recordId, String email, String comment, Decimal stepOrder, Boolean isBefore) {
        // Reuse the new methods to keep logic centralized
        createTokenOnly(recordId, email);
        sendEmailForPendingStep(recordId, email);
    }

    // ---------------------------------------------------------
    // 5. EXISTING: Fetch Data for Site
    // ---------------------------------------------------------
    public static Map<String, Object> getRecordData(String token) {
        System.debug('🚀 [START] getRecordData for token: ' + token);

        Approval_Token__c t = [
            SELECT Target_Record_ID__c, Approver_Email__c
            FROM Approval_Token__c
            WHERE Token__c = :token AND Status__c = 'Pending'
            LIMIT 1
        ];

        Id recId = t.Target_Record_ID__c;
        String objName = recId.getSObjectType().getDescribe().getName();

        List<String> fields = new List<String>();
        Schema.FieldSet fs = Schema.getGlobalDescribe()
                                .get(objName)
                                .getDescribe()
                                .FieldSets.getMap()
                                .get('Approval_Fields');
                                
        if(fs != null){
            for (Schema.FieldSetMember f : fs.getFields()) {
                fields.add(f.getFieldPath());
            }
        } else {
             // Fallback if FieldSet missing
             fields.add('Name'); 
        }

        String query = 'SELECT ' + String.join(fields, ',') + ' FROM ' + objName + ' WHERE Id = :recId';
        SObject recordData = Database.query(query)[0];

        return new Map<String, Object>{
            'data' => recordData,
            'objectType' => objName,
            'targetId' => recId
        };
    }
}