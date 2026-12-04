/**
 * Builds test records for Underwriter Assist tests. Test-only; never touches org data.
 */
@IsTest
public class TestDataFactory {

    /**
     * Builds loan applications with the given credit score and debt to income.
     * @param count Number of records
     * @param creditScore Credit score for every record (null allowed)
     * @param debtToIncome Debt to income percent for every record (null allowed)
     * @param doInsert Insert the records when true
     * @return The records
     */
    public static List<Loan_Application__c> createLoanApplications(Integer count, Decimal creditScore, Decimal debtToIncome, Boolean doInsert) {
        List<Loan_Application__c> applications = new List<Loan_Application__c>();
        for (Integer i = 0; i < count; i++) {
            applications.add(new Loan_Application__c(
                Loan_Type__c = 'Line of Credit',
                Loan_Amount__c = 300000,
                Credit_Score__c = creditScore,
                Debt_To_Income__c = debtToIncome,
                Missing_Documents__c = 'Bank statements, AR aging report',
                Risk_Rating__c = 'High',
                Status__c = 'Documents Pending'
            ));
        }
        if (doInsert) {
            insert applications;
        }
        return applications;
    }

    /**
     * Returns the auto-number names of the given inserted records.
     * @param applications Inserted records
     * @return Names in the same order
     */
    public static List<String> namesOf(List<Loan_Application__c> applications) {
        Map<Id, Loan_Application__c> byId = new Map<Id, Loan_Application__c>(
            [SELECT Id, Name FROM Loan_Application__c WHERE Id IN :applications]
        );
        List<String> names = new List<String>();
        for (Loan_Application__c application : applications) {
            names.add(byId.get(application.Id).Name);
        }
        return names;
    }
}
