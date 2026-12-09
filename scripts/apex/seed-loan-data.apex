// Seeds the Underwriter Assist demo data: 10 Accounts, 15 Contacts, 15 Loan_Application__c records.
// All names and figures are fictional.
//
// Run once, after deploying force-app:
//   sf apex run --file scripts/apex/seed-loan-data.apex --target-org <alias>
//
// Loan_Application__c.Name is an auto-number (LA-{0000}). In an org with no loan applications,
// the records get LA-0001 to LA-0015 in the order below, matching the docs and the test spec.
// The script stops if any Loan_Application__c records already exist, so it never creates duplicates.

if ([SELECT COUNT() FROM Loan_Application__c] > 0) {
    throw new IllegalArgumentException('Loan_Application__c already has records. Delete them first (see docs/09-cleanup.md) so the numbering starts at LA-0001.');
}

// account, applicant first, applicant last, loan type, amount, status, credit score, debt to income %, submitted, last status change, missing documents, risk rating
List<List<Object>> rows = new List<List<Object>>{
    new List<Object>{ 'Northwind Logistics',       'Maya',   'Patel',   'Line of Credit',     750000,  'Underwriting',      742, 31.5, Date.newInstance(2026, 11, 10), Date.newInstance(2026, 11, 18), null,                                       'Low' },
    new List<Object>{ 'Bluepeak Manufacturing',    'Laura',  'Chen',    'Business Term Loan', 2400000, 'Documents Pending', 688, 41.2, Date.newInstance(2026, 11, 2),  Date.newInstance(2026, 11, 4),  '2025 audited financials, Tax returns',     'Medium' },
    new List<Object>{ 'Crestline Health Partners', 'Tom',    'Walsh',   'Business Term Loan', 1500000, 'Underwriting',      715, 36.8, Date.newInstance(2026, 11, 20), Date.newInstance(2026, 11, 25), null,                                       'Medium' },
    new List<Object>{ 'Harbor Point Retail',       'Elena',  'Garcia',  'Line of Credit',     300000,  'Documents Pending', 655, 47.9, Date.newInstance(2026, 10, 28), Date.newInstance(2026, 10, 30), 'Bank statements, AR aging report',         'High' },
    new List<Object>{ 'Silverline Energy',         'Robert', 'Hayes',   'Business Term Loan', 5000000, 'Submitted',         760, 28.4, Date.newInstance(2026, 12, 1),  Date.newInstance(2026, 12, 1),  null,                                       null },
    new List<Object>{ 'Meridian Insurance Group',  'Grace',  'Miller',  'Line of Credit',     1200000, 'Approved',          781, 24.6, Date.newInstance(2026, 10, 15), Date.newInstance(2026, 11, 12), null,                                       'Low' },
    new List<Object>{ 'Oakridge Construction',     'Olivia', 'Bennett', 'Auto Loan',          185000,  'Underwriting',      668, 44.3, Date.newInstance(2026, 11, 5),  Date.newInstance(2026, 11, 8),  null,                                       'High' },
    new List<Object>{ 'Lumen Telecom',             'Hannah', 'Scott',   'Business Term Loan', 900000,  'Declined',          602, 52.1, Date.newInstance(2026, 10, 1),  Date.newInstance(2026, 10, 22), null,                                       'High' },
    new List<Object>{ 'Greenfield Agritech',       'Nora',   'Fischer', 'Business Term Loan', 450000,  'Documents Pending', 701, 39.0, Date.newInstance(2026, 11, 15), Date.newInstance(2026, 11, 17), 'Personal guarantee, Farm lease agreement', 'Medium' },
    new List<Object>{ 'Summit Education Trust',    'Sophia', 'Turner',  'Line of Credit',     150000,  'Underwriting',      724, 33.7, Date.newInstance(2026, 11, 26), Date.newInstance(2026, 11, 28), null,                                       'Low' },
    new List<Object>{ 'Northwind Logistics',       'Daniel', 'Brooks',  'Auto Loan',          95000,   'Approved',          738, 29.9, Date.newInstance(2026, 10, 20), Date.newInstance(2026, 11, 1),  null,                                       'Low' },
    new List<Object>{ 'Crestline Health Partners', 'Priya',  'Nair',    'Home Loan',          640000,  'Underwriting',      694, 43.8, Date.newInstance(2026, 11, 12), Date.newInstance(2026, 11, 14), null,                                       'Medium' },
    new List<Object>{ 'Silverline Energy',         'Aisha',  'Khan',    'Personal Loan',      40000,   'Withdrawn',         712, 35.2, Date.newInstance(2026, 10, 10), Date.newInstance(2026, 10, 25), null,                                       null },
    new List<Object>{ 'Oakridge Construction',     'Ravi',   'Iyer',    'Business Term Loan', 1100000, 'Submitted',         677, 45.6, Date.newInstance(2026, 11, 30), Date.newInstance(2026, 11, 30), 'Project contracts, Insurance certificate',  null },
    new List<Object>{ 'Harbor Point Retail',       'Kevin',  'Hart',    'Personal Loan',      25000,   'Documents Pending', 640, 49.5, Date.newInstance(2026, 11, 8),  Date.newInstance(2026, 11, 9),  'Pay stubs',                                'High' }
};

// 1. Accounts (one per distinct business name)
Map<String, Account> accountsByName = new Map<String, Account>();
for (List<Object> row : rows) {
    String accountName = (String) row[0];
    if (!accountsByName.containsKey(accountName)) {
        accountsByName.put(accountName, new Account(Name = accountName));
    }
}
insert accountsByName.values();

// 2. Contacts (one primary applicant per application)
List<Contact> applicants = new List<Contact>();
for (List<Object> row : rows) {
    applicants.add(new Contact(
        FirstName = (String) row[1],
        LastName = (String) row[2],
        AccountId = accountsByName.get((String) row[0]).Id
    ));
}
insert applicants;

// 3. Loan applications, in order, so the auto-numbers run LA-0001 to LA-0015
List<Loan_Application__c> applications = new List<Loan_Application__c>();
for (Integer i = 0; i < rows.size(); i++) {
    List<Object> row = rows[i];
    applications.add(new Loan_Application__c(
        Account__c = accountsByName.get((String) row[0]).Id,
        Primary_Applicant__c = applicants[i].Id,
        Loan_Type__c = (String) row[3],
        Loan_Amount__c = Decimal.valueOf(String.valueOf(row[4])),
        Status__c = (String) row[5],
        Credit_Score__c = Decimal.valueOf(String.valueOf(row[6])),
        Debt_To_Income__c = Decimal.valueOf(String.valueOf(row[7])),
        Submitted_Date__c = (Date) row[8],
        Last_Status_Change__c = (Date) row[9],
        Missing_Documents__c = (String) row[10],
        Risk_Rating__c = (String) row[11]
    ));
}
insert applications;

System.debug(LoggingLevel.INFO, 'Seeded ' + accountsByName.size() + ' accounts, ' + applicants.size() + ' contacts, ' + applications.size() + ' loan applications.');
