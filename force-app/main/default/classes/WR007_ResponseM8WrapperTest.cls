/**
 * @author D&A TECHNOLOGIES
 * @date 14 Avril 2026 (IMA)
 * @description Test class for WR007_ResponseM8Wrapper wrapper class
 */
@isTest
public with sharing class WR007_ResponseM8WrapperTest {

    static User testUser;
    static {
        testUser = TestFactoryDefaults.createAdminUser('TestUserWR007', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
    }

    // -------------------------------------------------------
    // TEST 1 : Constructeur par défaut
    // WhtFlatFile et BankFlatFile initialisés, Errors null
    // -------------------------------------------------------
    @IsTest
    public static void defaultConstructorTest() {
        System.runAs(testUser) {
            Test.startTest();
            WR007_ResponseM8Wrapper wrapper = new WR007_ResponseM8Wrapper();
            Test.stopTest();

            System.assertNotEquals(null, wrapper.WhtFlatFile);
            System.assertNotEquals(null, wrapper.BankFlatFile);
            System.assertEquals(null, wrapper.Errors);
            System.assertNotEquals(null, wrapper.WhtFlatFile.FH);
            System.assertNotEquals(null, wrapper.BankFlatFile.FH);
            System.debug('>>> WhtFlatFile.FH : ' + wrapper.WhtFlatFile.FH);
        }
    }

    // -------------------------------------------------------
    // TEST 2 : Constructeur avec liste d'erreurs
    // -------------------------------------------------------
    @IsTest
    public static void errorConstructorTest() {
        System.runAs(testUser) {
            List<WR007_ResponseM8Wrapper.Error> errors = new List<WR007_ResponseM8Wrapper.Error>{
                new WR007_ResponseM8Wrapper.Error('ERR001', 'Erreur M8'),
                new WR007_ResponseM8Wrapper.Error('ERR002', 'Champ manquant')
            };

            Test.startTest();
            WR007_ResponseM8Wrapper wrapper = new WR007_ResponseM8Wrapper(errors);
            Test.stopTest();

            System.assertEquals(2,        wrapper.Errors.size());
            System.assertEquals('ERR001', wrapper.Errors[0].codeError);
            System.assertEquals('Erreur M8', wrapper.Errors[0].msgError);
            System.assertEquals('ERR002', wrapper.Errors[1].codeError);
            System.debug('>>> Errors : ' + wrapper.Errors);
        }
    }

    // -------------------------------------------------------
    // TEST 3 : Classe Error — constructeur et champs
    // -------------------------------------------------------
    @IsTest
    public static void errorClassTest() {
        System.runAs(testUser) {
            Test.startTest();
            WR007_ResponseM8Wrapper.Error err = new WR007_ResponseM8Wrapper.Error('ERR999', 'Message test');
            Test.stopTest();

            System.assertEquals('ERR999',       err.codeError);
            System.assertEquals('Message test', err.msgError);
            System.debug('>>> Error : ' + err.codeError);
        }
    }

    // -------------------------------------------------------
    // TEST 4 : FH_Wrapper — constructeur par défaut
    // recordType='FH', montants='0', sendingDate initialisé
    // -------------------------------------------------------
    @IsTest
    public static void fhWrapperDefaultConstructorTest() {
        System.runAs(testUser) {
            Test.startTest();
            WR007_ResponseM8Wrapper.FH_Wrapper fh = new WR007_ResponseM8Wrapper.FH_Wrapper();
            Test.stopTest();

            System.assertEquals('FH', fh.recordType);
            System.assertEquals('0',  fh.totalAmountOfLines);
            System.assertEquals('0',  fh.totalAmountOfDebit);
            System.assertEquals('0',  fh.totalAmountOfCredit);
            System.assertNotEquals(null, fh.sendingDate);
            System.assertEquals(8, fh.sendingDate.length());
            System.debug('>>> FH.sendingDate : ' + fh.sendingDate);
        }
    }

    // -------------------------------------------------------
    // TEST 5 : FH_Wrapper — affecte et lit tous les champs
    // -------------------------------------------------------
    @IsTest
    public static void fhWrapperSetFieldsTest() {
        System.runAs(testUser) {
            Test.startTest();
            WR007_ResponseM8Wrapper.FH_Wrapper fh = new WR007_ResponseM8Wrapper.FH_Wrapper();
            fh.feederCode              = 'SF';
            fh.countryCode             = 'MA';
            fh.copernicInterfaceNumber = '003';
            fh.countOfTotalRecords     = '20';
            fh.countOfDocuments        = '10';
            fh.totalAmountOfLines      = '5000.00';
            fh.totalAmountOfDebit      = '3000.00';
            fh.totalAmountOfCredit     = '2000.00';
            Test.stopTest();

            System.assertEquals('SF',      fh.feederCode);
            System.assertEquals('MA',      fh.countryCode);
            System.assertEquals('003',     fh.copernicInterfaceNumber);
            System.assertEquals('20',      fh.countOfTotalRecords);
            System.assertEquals('10',      fh.countOfDocuments);
            System.assertEquals('5000.00', fh.totalAmountOfLines);
            System.debug('>>> FH fields OK');
        }
    }

    // -------------------------------------------------------
    // TEST 6 : FH_Wrapper — liste de DH
    // -------------------------------------------------------
    @IsTest
    public static void fhWrapperDHListTest() {
        System.runAs(testUser) {
            Test.startTest();
            WR007_ResponseM8Wrapper.FH_Wrapper fh = new WR007_ResponseM8Wrapper.FH_Wrapper();
            WR007_ResponseM8Wrapper.DH_Wrapper dh = new WR007_ResponseM8Wrapper.DH_Wrapper();
            fh.DH = new List<WR007_ResponseM8Wrapper.DH_Wrapper>{ dh };
            Test.stopTest();

            System.assertEquals(1,    fh.DH.size());
            System.assertEquals('DH', fh.DH[0].recordTypeIndicator);
            System.debug('>>> FH.DH size : ' + fh.DH.size());
        }
    }

    // -------------------------------------------------------
    // TEST 7 : DH_Wrapper — constructeur par défaut
    // -------------------------------------------------------
    @IsTest
    public static void dhWrapperDefaultConstructorTest() {
        System.runAs(testUser) {
            Test.startTest();
            WR007_ResponseM8Wrapper.DH_Wrapper dh = new WR007_ResponseM8Wrapper.DH_Wrapper();
            Test.stopTest();

            System.assertEquals('DH', dh.recordTypeIndicator);
            System.assertEquals(null, dh.vendorID);
            System.assertEquals(null, dh.name);
            System.debug('>>> DH.recordTypeIndicator : ' + dh.recordTypeIndicator);
        }
    }

    // -------------------------------------------------------
    // TEST 8 : DH_Wrapper — affecte et lit les champs identité fournisseur
    // -------------------------------------------------------
    @IsTest
    public static void dhWrapperIdentityFieldsTest() {
        System.runAs(testUser) {
            Test.startTest();
            WR007_ResponseM8Wrapper.DH_Wrapper dh = new WR007_ResponseM8Wrapper.DH_Wrapper();
            dh.vendorID              = 'V001';
            dh.title                 = 'M';
            dh.isrNumber             = 'ISR001';
            dh.groupKey              = 'GRP01';
            dh.country               = 'MA';
            dh.name                  = 'Fournisseur Test';
            dh.usualName             = 'Fourni Test';
            dh.parentCompany         = 'Holding SA';
            dh.otherName             = 'Autre Nom';
            dh.vendorAccountGroup    = 'ZMA1';
            dh.alternativePayee      = 'ALT001';
            Test.stopTest();

            System.assertEquals('V001',            dh.vendorID);
            System.assertEquals('M',               dh.title);
            System.assertEquals('MA',              dh.country);
            System.assertEquals('Fournisseur Test', dh.name);
            System.assertEquals('ZMA1',            dh.vendorAccountGroup);
            System.debug('>>> DH identity fields OK');
        }
    }

    // -------------------------------------------------------
    // TEST 9 : DH_Wrapper — affecte et lit les champs adresse
    // -------------------------------------------------------
    @IsTest
    public static void dhWrapperAddressFieldsTest() {
        System.runAs(testUser) {
            Test.startTest();
            WR007_ResponseM8Wrapper.DH_Wrapper dh = new WR007_ResponseM8Wrapper.DH_Wrapper();
            dh.city            = 'Casablanca';
            dh.district        = 'Ain Sebaa';
            dh.poBox           = 'BP 1234';
            dh.poBoxPostalCode = '20000';
            dh.postalCode      = '20100';
            dh.region          = 'Grand Casablanca';
            dh.street          = '180 Rue Test';
            dh.poBoxCity       = 'Casablanca';
            Test.stopTest();

            System.assertEquals('Casablanca',      dh.city);
            System.assertEquals('Ain Sebaa',       dh.district);
            System.assertEquals('BP 1234',         dh.poBox);
            System.assertEquals('20000',           dh.poBoxPostalCode);
            System.assertEquals('20100',           dh.postalCode);
            System.assertEquals('Grand Casablanca', dh.region);
            System.assertEquals('180 Rue Test',    dh.street);
            System.debug('>>> DH address fields OK');
        }
    }

    // -------------------------------------------------------
    // TEST 10 : DH_Wrapper — affecte et lit les champs divers
    // -------------------------------------------------------
    @IsTest
    public static void dhWrapperMiscFieldsTest() {
        System.runAs(testUser) {
            Test.startTest();
            WR007_ResponseM8Wrapper.DH_Wrapper dh = new WR007_ResponseM8Wrapper.DH_Wrapper();
            dh.sortField            = 'SORT01';
            dh.language             = 'FR';
            dh.phone                = '+212600000000';
            dh.fax                  = '+212522000000';
            dh.tradingPartner       = 'TP001';
            dh.tvaNumber            = 'MA123456789';
            dh.soleProprieter       = 'false';
            dh.taxNumber1           = 'TAX001';
            dh.taxNumber2           = 'TAX002';
            dh.placeOfBirth         = 'Casablanca';
            dh.dateOfBirth          = '19800101';
            dh.sex                  = 'M';
            dh.profession           = 'Ingénieur';
            dh.taxNumber4           = 'TAX004';
            dh.nameOfRepresentative = 'Mohamed Test';
            Test.stopTest();

            System.assertEquals('FR',           dh.language);
            System.assertEquals('+212600000000', dh.phone);
            System.assertEquals('MA123456789',  dh.tvaNumber);
            System.assertEquals('false',        dh.soleProprieter);
            System.assertEquals('TAX001',       dh.taxNumber1);
            System.assertEquals('Casablanca',   dh.placeOfBirth);
            System.assertEquals('M',            dh.sex);
            System.debug('>>> DH misc fields OK');
        }
    }

    // -------------------------------------------------------
    // TEST 11 : DH_Wrapper — liste de DL
    // -------------------------------------------------------
    @IsTest
    public static void dhWrapperDLListTest() {
        System.runAs(testUser) {
            Test.startTest();
            WR007_ResponseM8Wrapper.DH_Wrapper dh = new WR007_ResponseM8Wrapper.DH_Wrapper();
            WR007_ResponseM8Wrapper.DL_Wrapper dl1 = new WR007_ResponseM8Wrapper.DL_Wrapper();
            WR007_ResponseM8Wrapper.DL_Wrapper dl2 = new WR007_ResponseM8Wrapper.DL_Wrapper();
            dh.DL = new List<WR007_ResponseM8Wrapper.DL_Wrapper>{ dl1, dl2 };
            Test.stopTest();

            System.assertEquals(2,    dh.DL.size());
            System.assertEquals('DL', dh.DL[0].recordTypeIndicator);
            System.assertEquals('DL', dh.DL[1].recordTypeIndicator);
            System.debug('>>> DH.DL size : ' + dh.DL.size());
        }
    }

    // -------------------------------------------------------
    // TEST 12 : DL_Wrapper — constructeur par défaut
    // -------------------------------------------------------
    @IsTest
    public static void dlWrapperDefaultConstructorTest() {
        System.runAs(testUser) {
            Test.startTest();
            WR007_ResponseM8Wrapper.DL_Wrapper dl = new WR007_ResponseM8Wrapper.DL_Wrapper();
            Test.stopTest();

            System.assertEquals('DL', dl.recordTypeIndicator);
            System.assertEquals(null, dl.companyCode);
            System.assertEquals(null, dl.whtType);
            System.debug('>>> DL.recordTypeIndicator : ' + dl.recordTypeIndicator);
        }
    }

    // -------------------------------------------------------
    // TEST 13 : DL_Wrapper — affecte et lit tous les champs
    // -------------------------------------------------------
    @IsTest
    public static void dlWrapperSetFieldsTest() {
        System.runAs(testUser) {
            Test.startTest();
            WR007_ResponseM8Wrapper.DL_Wrapper dl = new WR007_ResponseM8Wrapper.DL_Wrapper();
            dl.companyCode           = 'MA01';
            dl.whtType               = 'W1';
            dl.subjectToWht          = 'true';
            dl.recipientType         = 'K1';
            dl.whtNumber             = 'WHT001';
            dl.whtCode               = 'WC01';
            dl.exemptionNumber       = 'EX001';
            dl.exemptionRate         = '10.00';
            dl.exemptionBeginDate    = '20260101';
            dl.exemptionEndDate      = '20261231';
            dl.exemptionReason       = 'Exonération test';
            dl.paymentTerms          = 'NET30';
            dl.clerk                 = 'CLK001';
            dl.accountMemo           = 'Memo test';
            dl.remitAdviceEmail      = 'test@fournisseur.ma';
            dl.whtCountry            = 'MA';
            dl.paymentMethod         = 'T';
            dl.ediFlag               = 'X';
            dl.previousAccountNumber = 'ACC001';
            Test.stopTest();

            System.assertEquals('MA01',    dl.companyCode);
            System.assertEquals('W1',      dl.whtType);
            System.assertEquals('true',    dl.subjectToWht);
            System.assertEquals('K1',      dl.recipientType);
            System.assertEquals('10.00',   dl.exemptionRate);
            System.assertEquals('20260101', dl.exemptionBeginDate);
            System.assertEquals('20261231', dl.exemptionEndDate);
            System.assertEquals('MA',      dl.whtCountry);
            System.assertEquals('T',       dl.paymentMethod);
            System.assertEquals('X',       dl.ediFlag);
            System.debug('>>> DL fields OK');
        }
    }

    // -------------------------------------------------------
    // TEST 14 : BankFH_Wrapper — constructeur par défaut
    // -------------------------------------------------------
    @IsTest
    public static void bankFhWrapperDefaultConstructorTest() {
        System.runAs(testUser) {
            Test.startTest();
            WR007_ResponseM8Wrapper.BankFH_Wrapper bfh = new WR007_ResponseM8Wrapper.BankFH_Wrapper();
            Test.stopTest();

            System.assertEquals('FH', bfh.recordType);
            System.assertEquals('0',  bfh.totalAmountOfLines);
            System.assertEquals('0',  bfh.totalAmountOfDebit);
            System.assertEquals('0',  bfh.totalAmountOfCredit);
            System.assertNotEquals(null, bfh.sendingDate);
            System.assertEquals(8, bfh.sendingDate.length());
            System.debug('>>> BankFH.sendingDate : ' + bfh.sendingDate);
        }
    }

    // -------------------------------------------------------
    // TEST 15 : BankFH_Wrapper — affecte et lit les champs
    // -------------------------------------------------------
    @IsTest
    public static void bankFhWrapperSetFieldsTest() {
        System.runAs(testUser) {
            Test.startTest();
            WR007_ResponseM8Wrapper.BankFH_Wrapper bfh = new WR007_ResponseM8Wrapper.BankFH_Wrapper();
            bfh.feederCode              = 'SF';
            bfh.countryCode             = 'MA';
            bfh.copernicInterfaceNumber = '005';
            bfh.countOfTotalRecords     = '15';
            bfh.countOfDocuments        = '8';
            bfh.totalAmountOfLines      = '3000.00';
            bfh.totalAmountOfDebit      = '1500.00';
            bfh.totalAmountOfCredit     = '1500.00';
            Test.stopTest();

            System.assertEquals('SF',      bfh.feederCode);
            System.assertEquals('MA',      bfh.countryCode);
            System.assertEquals('005',     bfh.copernicInterfaceNumber);
            System.assertEquals('15',      bfh.countOfTotalRecords);
            System.assertEquals('3000.00', bfh.totalAmountOfLines);
            System.debug('>>> BankFH fields OK');
        }
    }

    // -------------------------------------------------------
    // TEST 16 : BC_Wrapper — constructeur et champs
    // -------------------------------------------------------
    @IsTest
    public static void bcWrapperSetFieldsTest() {
        System.runAs(testUser) {
            Test.startTest();
            WR007_ResponseM8Wrapper.BC_Wrapper bc = new WR007_ResponseM8Wrapper.BC_Wrapper();
            bc.vendorId            = 'V001';
            bc.country             = 'MA';
            bc.bankId              = 'BANK001';
            bc.accountNumber       = '00123456789';
            bc.controlKey          = '09';
            bc.numberInCollection  = '1';
            bc.bankDetails         = 'Détails banque test';
            bc.accountHolder       = 'Fournisseur SA';
            bc.iban                = 'MA64011519000001205000534921';
            bc.bankName            = 'Banque Populaire';
            Test.stopTest();

            System.assertEquals('V001',        bc.vendorId);
            System.assertEquals('MA',          bc.country);
            System.assertEquals('BANK001',     bc.bankId);
            System.assertEquals('00123456789', bc.accountNumber);
            System.assertEquals('09',          bc.controlKey);
            System.assertEquals('Fournisseur SA', bc.accountHolder);
            System.assertEquals('MA64011519000001205000534921', bc.iban);
            System.assertEquals('Banque Populaire', bc.bankName);
            System.debug('>>> BC fields OK');
        }
    }

    // -------------------------------------------------------
    // TEST 17 : BankFH_Wrapper — liste de BC
    // -------------------------------------------------------
    @IsTest
    public static void bankFhWrapperBCListTest() {
        System.runAs(testUser) {
            Test.startTest();
            WR007_ResponseM8Wrapper.BankFH_Wrapper bfh = new WR007_ResponseM8Wrapper.BankFH_Wrapper();
            WR007_ResponseM8Wrapper.BC_Wrapper bc1 = new WR007_ResponseM8Wrapper.BC_Wrapper();
            bc1.vendorId = 'V001';
            WR007_ResponseM8Wrapper.BC_Wrapper bc2 = new WR007_ResponseM8Wrapper.BC_Wrapper();
            bc2.vendorId = 'V002';
            bfh.BC = new List<WR007_ResponseM8Wrapper.BC_Wrapper>{ bc1, bc2 };
            Test.stopTest();

            System.assertEquals(2,     bfh.BC.size());
            System.assertEquals('V001', bfh.BC[0].vendorId);
            System.assertEquals('V002', bfh.BC[1].vendorId);
            System.debug('>>> BankFH.BC size : ' + bfh.BC.size());
        }
    }

    // -------------------------------------------------------
    // TEST 18 : Scénario complet WhtFlatFile : FH > DH > DL
    // -------------------------------------------------------
    @IsTest
    public static void fullWhtStructureTest() {
        System.runAs(testUser) {
            Test.startTest();
            WR007_ResponseM8Wrapper wrapper = new WR007_ResponseM8Wrapper();

            WR007_ResponseM8Wrapper.DH_Wrapper dh = new WR007_ResponseM8Wrapper.DH_Wrapper();
            dh.vendorID = 'V001';
            dh.country  = 'MA';

            WR007_ResponseM8Wrapper.DL_Wrapper dl = new WR007_ResponseM8Wrapper.DL_Wrapper();
            dl.companyCode = 'MA01';
            dl.whtType     = 'W1';
            dh.DL = new List<WR007_ResponseM8Wrapper.DL_Wrapper>{ dl };

            wrapper.WhtFlatFile.FH.DH = new List<WR007_ResponseM8Wrapper.DH_Wrapper>{ dh };
            Test.stopTest();

            System.assertEquals(1,     wrapper.WhtFlatFile.FH.DH.size());
            System.assertEquals(1,     wrapper.WhtFlatFile.FH.DH[0].DL.size());
            System.assertEquals('MA01', wrapper.WhtFlatFile.FH.DH[0].DL[0].companyCode);
            System.debug('>>> WhtFlatFile structure complète OK');
        }
    }

    // -------------------------------------------------------
    // TEST 19 : Scénario complet BankFlatFile : FH > BC
    // -------------------------------------------------------
    @IsTest
    public static void fullBankStructureTest() {
        System.runAs(testUser) {
            Test.startTest();
            WR007_ResponseM8Wrapper wrapper = new WR007_ResponseM8Wrapper();

            WR007_ResponseM8Wrapper.BC_Wrapper bc = new WR007_ResponseM8Wrapper.BC_Wrapper();
            bc.vendorId     = 'V001';
            bc.iban         = 'MA64011519000001205000534921';
            bc.accountHolder = 'Fournisseur SA';

            wrapper.BankFlatFile.FH.BC = new List<WR007_ResponseM8Wrapper.BC_Wrapper>{ bc };
            Test.stopTest();

            System.assertEquals(1,     wrapper.BankFlatFile.FH.BC.size());
            System.assertEquals('V001', wrapper.BankFlatFile.FH.BC[0].vendorId);
            System.assertEquals('Fournisseur SA', wrapper.BankFlatFile.FH.BC[0].accountHolder);
            System.debug('>>> BankFlatFile structure complète OK');
        }
    }
}