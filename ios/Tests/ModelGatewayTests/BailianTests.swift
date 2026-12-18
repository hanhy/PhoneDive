import XCTest
@testable import RoubaoModel

final class BailianTests: XCTestCase {
    private let host = "workspace.cn-beijing.maas.aliyuncs.com"

    func testSingleToolViaCompatibleGateway() async throws {
        try await checkSingleTool(host: host, model: "qwen3.6-plus")
    }

    func testDeepSeekFlashImageAndTools() async throws {
        for domain in [ProviderHTTPClient.tokenPlanHost, host] {
            try await checkSingleTool(host: domain, model: "deepseek-v4.1-flash-1214")
        }
    }

    private func checkSingleTool(host: String, model: String) async throws {
        let options = URLSessionConfiguration.ephemeral
        options.protocolClasses = [MockTransport.self]
        let session = URLSession(configuration: options)
        let config = LLMConfig(chatURL: URL(string: "https://\(host)/compatible-mode/v1/chat/completions")!,
                               apiKey: "mock-key", model: model, maxSteps: 2, systemPrompt: "")
        for (tools, expected) in [(PhoneVisualTarget.tools, "visual_target"), (PhoneCompletionReview.tools, "completion_check")] {
            let image = "data:image/png;base64,AA=="
            let parts: [[String: Any]] = [["type": "text", "text": "test"],
                                         ["type": "image_url", "image_url": ["url": image]]]
            _ = try await ModelGateway.complete(messages: [["role": "user", "content": parts]],
                                                config: config, session: session, toolSchemas: tools, requireTool: true)
            let request = try XCTUnwrap(MockTransport.requests.last)
            XCTAssertEqual(request.url, config.chatURL)
            let body: Data
            if let data = request.httpBody { body = data }
            else {
                let stream = try XCTUnwrap(request.httpBodyStream)
                stream.open()
                defer { stream.close() }
                var data = Data(), buffer = [UInt8](repeating: 0, count: 4096)
                while stream.hasBytesAvailable {
                    let n = stream.read(&buffer, maxLength: buffer.count)
                    if n <= 0 { break }
                    data.append(buffer, count: n)
                }
                body = data
            }
            let json = try XCTUnwrap(JSONSerialization.jsonObject(with: body) as? [String: Any])
            XCTAssertEqual(json["model"] as? String, model)
            let message = (json["messages"] as? [[String: Any]])?.first
            let content = message?["content"] as? [[String: Any]]
            XCTAssertEqual((content?.last?["image_url"] as? [String: Any])?["url"] as? String, image)
            if model == ProviderHTTPClient.bailianFlash {
                XCTAssertEqual(json["tool_choice"] as? String, "required")
            } else {
                let choice = try XCTUnwrap(json["tool_choice"] as? [String: Any])
                XCTAssertEqual((choice["function"] as? [String: String])?["name"], expected)
            }
            XCTAssertEqual(json["enable_thinking"] as? Bool, false)
        }
    }

    func testMultipleToolsAndOtherProviders() {
        var body: [String: Any] = ["model": "qwen3.6-plus", "tools": ModelGateway.tools, "tool_choice": "required"]
        ProviderHTTPClient.adaptBailian(&body, host: "other.invalid")
        XCTAssertEqual(body["tool_choice"] as? String, "required")
        ProviderHTTPClient.adaptBailian(&body, host: "dashscope.aliyuncs.com")
        XCTAssertNil(body["tool_choice"])
        XCTAssertEqual((body["tools"] as? [[String: Any]])?.count, ModelGateway.tools.count)
    }
}
