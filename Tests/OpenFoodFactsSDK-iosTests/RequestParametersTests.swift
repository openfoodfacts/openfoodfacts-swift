import Foundation
import Testing
@testable import OpenFoodFactsSDK

@Suite("User credentials")
struct UserTests {

    /// The write API authenticates with `user_id` and `password`:
    /// https://openfoodfacts.github.io/openfoodfacts-server/api/ref-v2/#post-/cgi/product_jqm2.pl
    @Test func credentialsUseTheParameterNamesExpectedByTheAPI() {
        let parameters = User(comment: "hello", userId: "alice", password: "secret").toMap()

        #expect(parameters == ["user_id": "alice", "password": "secret", "comment": "hello"])
    }
}

@Suite("Product query parameters")
struct ProductQueryConfigurationTests {

    @Test func languagesAreSentInOrder() {
        let parameters = ProductQueryConfiguration(barcode: "123", languages: [.FRENCH, .ENGLISH]).getParametersMap()

        #expect(parameters["lc"] == "fr,en")
        #expect(parameters["tags_lc"] == "fr")
    }

    @Test func languageParametersAreOmittedByDefault() {
        let parameters = ProductQueryConfiguration(barcode: "123").getParametersMap()

        #expect(parameters["lc"] == nil)
        #expect(parameters["tags_lc"] == nil)
        #expect(parameters["fields"] == nil)
    }

    @Test func localizedFieldsAreExpandedForEachLanguage() {
        let parameters = ProductQueryConfiguration(
            barcode: "123",
            languages: [.FRENCH, .ENGLISH],
            fields: [.barcode, .nameInLanguages]
        ).getParametersMap()

        #expect(parameters["fields"] == "code,product_name_fr,product_name_en")
    }

    @Test func requestingAllFieldsDoesNotFilterThem() {
        let parameters = ProductQueryConfiguration(barcode: "123", fields: [.barcode, .all]).getParametersMap()

        #expect(parameters["fields"] == nil)
    }

    @Test func countryOverridesTheGlobalOne() {
        let parameters = ProductQueryConfiguration(barcode: "123", country: .FRANCE).getParametersMap()

        #expect(parameters["cc"] == OpenFoodFactsCountry.FRANCE.rawValue)
    }

    @Test func countryFallsBackToTheGlobalOne() {
        let parameters = ProductQueryConfiguration(barcode: "123").getParametersMap()

        #expect(parameters["cc"] == OFFConfig.shared.country.rawValue)
    }
}

@Suite("Submitted product conversion")
struct ConvertToProductTests {

    private let submitted = [
        "code": "5900102025473",
        "product_name": "Biscuits",
        "nutrition_data_per": "serving",
        "nutriment_fat": "3.5",
        "nutriment_fat_unit": "g"
    ]

    @Test func nutrimentsAreKeptUnderTheKeysReturnedByTheAPI() throws {
        let product = try #require(submitted.convertToProduct())

        #expect(product.code == "5900102025473")
        #expect(product.productName == "Biscuits")
        #expect(product.nutriments?["fat_serving"] as? String == "3.5")
        #expect(product.nutriments?["fat_unit"] as? String == "g")
        #expect(product.nutriments?.count == 2)
    }

    @Test func nutrimentsDefaultToOneHundredGrams() throws {
        var body = submitted
        body["nutrition_data_per"] = nil

        let product = try #require(body.convertToProduct())

        #expect(product.nutriments?["fat_100g"] as? String == "3.5")
    }

    @Test func productWithoutBarcodeIsRejected() {
        #expect(["product_name": "Biscuits"].convertToProduct() == nil)
    }
}
