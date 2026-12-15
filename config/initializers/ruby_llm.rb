# AI (OpenAI) used by the playlist suggestions
RubyLLM.configure do |config|
  config.openai_api_key = ENV["OPENAI_API_KEY"]
  config.default_model = "gpt-5.4-mini" 
end
