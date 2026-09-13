#include <cmath>
#include <cctype>
#include <iomanip>
#include <iostream>
#include <sstream>
#include <string>

#define exprtk_disable_enhanced_features
#include "../vendor/exprtk.hpp"

namespace {

bool is_identifier_char(char value) {
  return std::isalnum(static_cast<unsigned char>(value)) || value == '_';
}

std::size_t previous_primary_start(const std::string& expression) {
  std::size_t end = expression.size();
  while (end > 0 && std::isspace(static_cast<unsigned char>(expression[end - 1]))) {
    --end;
  }
  if (end == 0) return std::string::npos;

  const char last = expression[end - 1];
  if (last == ')' || last == ']' || last == '}') {
    const char open = last == ')' ? '(' : (last == ']' ? '[' : '{');
    int depth = 1;
    std::size_t start = end - 1;
    while (start > 0 && depth > 0) {
      --start;
      if (expression[start] == last) ++depth;
      else if (expression[start] == open) --depth;
    }
    if (depth != 0) return std::string::npos;

    if (open == '(') {
      std::size_t function_start = start;
      while (function_start > 0 && is_identifier_char(expression[function_start - 1])) {
        --function_start;
      }
      if (function_start < start) start = function_start;
    }
    return start;
  }

  if (std::isdigit(static_cast<unsigned char>(last)) || last == '.') {
    std::size_t start = end;
    while (start > 0 &&
           (std::isdigit(static_cast<unsigned char>(expression[start - 1])) || expression[start - 1] == '.')) {
      --start;
    }
    if (start >= 2 && (expression[start - 1] == '+' || expression[start - 1] == '-') &&
        (expression[start - 2] == 'e' || expression[start - 2] == 'E')) {
      start -= 2;
      while (start > 0 &&
             (std::isdigit(static_cast<unsigned char>(expression[start - 1])) || expression[start - 1] == '.')) {
        --start;
      }
    } else if (start > 0 && (expression[start - 1] == 'e' || expression[start - 1] == 'E')) {
      --start;
      while (start > 0 &&
             (std::isdigit(static_cast<unsigned char>(expression[start - 1])) || expression[start - 1] == '.')) {
        --start;
      }
    }
    return start;
  }

  if (is_identifier_char(last)) {
    std::size_t start = end - 1;
    while (start > 0 && is_identifier_char(expression[start - 1])) --start;
    return start;
  }

  return std::string::npos;
}

bool right_hand_value_follows(const std::string& expression, std::size_t percent_index) {
  std::size_t cursor = percent_index + 1;
  while (cursor < expression.size() && std::isspace(static_cast<unsigned char>(expression[cursor]))) {
    ++cursor;
  }
  if (cursor == expression.size()) return false;

  const char next = expression[cursor];
  if (std::isdigit(static_cast<unsigned char>(next)) || next == '.' || next == '(') return true;
  if (!std::isalpha(static_cast<unsigned char>(next)) && next != '_') return false;

  std::size_t end = cursor + 1;
  while (end < expression.size() && is_identifier_char(expression[end])) ++end;
  const std::string word = expression.substr(cursor, end - cursor);
  return word != "and" && word != "or" && word != "xor" && word != "xnor" &&
         word != "nand" && word != "nor" && word != "mand" && word != "mor";
}

bool expand_percentages(const std::string& input, std::string& output) {
  output.clear();
  output.reserve(input.size() + 16);

  for (std::size_t index = 0; index < input.size(); ++index) {
    if (input[index] != '%' || right_hand_value_follows(input, index)) {
      output.push_back(input[index]);
      continue;
    }

    const std::size_t start = previous_primary_start(output);
    if (start == std::string::npos) return false;
    const std::string primary = output.substr(start);
    output.replace(start, output.size() - start, "(" + primary + " / 100)");
  }
  return true;
}

bool contains_program_syntax(const std::string& expression) {
  return expression.find_first_of(":;{}[]'\"") != std::string::npos;
}

bool is_word_operator(const std::string& token) {
  return token == "and" || token == "or" || token == "xor" || token == "xnor" ||
         token == "nand" || token == "nor" || token == "mand" || token == "mor" ||
         token == "not";
}

bool contains_implicit_multiplication(const std::string& expression) {
  enum class Token { none, value, identifier, open, close, operation };
  Token previous = Token::none;

  for (std::size_t index = 0; index < expression.size();) {
    const char current = expression[index];
    if (std::isspace(static_cast<unsigned char>(current))) {
      ++index;
      continue;
    }

    if (std::isdigit(static_cast<unsigned char>(current)) || current == '.') {
      if (previous == Token::value || previous == Token::identifier || previous == Token::close) return true;
      char* end = nullptr;
      std::strtod(expression.c_str() + index, &end);
      if (end == expression.c_str() + index) return true;
      index = static_cast<std::size_t>(end - expression.c_str());
      previous = Token::value;
      continue;
    }

    if (std::isalpha(static_cast<unsigned char>(current)) || current == '_') {
      std::size_t end = index + 1;
      while (end < expression.size() && is_identifier_char(expression[end])) ++end;
      const std::string token = expression.substr(index, end - index);
      if (is_word_operator(token)) {
        previous = Token::operation;
      } else {
        if (previous == Token::value || previous == Token::identifier || previous == Token::close) return true;
        previous = Token::identifier;
      }
      index = end;
      continue;
    }

    if (current == '(') {
      if (previous == Token::value || previous == Token::close) return true;
      previous = Token::open;
    } else if (current == ')') {
      previous = Token::close;
    } else {
      previous = Token::operation;
    }
    ++index;
  }
  return false;
}

std::string format_result(double value) {
  std::ostringstream stream;
  stream << std::setprecision(15) << std::defaultfloat << value;
  return stream.str();
}

}  // namespace

int main(int argc, char** argv) {
  if (argc != 2) return 64;

  const std::string input = argv[1];
  if (input.empty() || input.size() > 4096 || contains_program_syntax(input)) return 2;

  std::string expression_text;
  if (!expand_percentages(input, expression_text)) return 2;
  if (contains_implicit_multiplication(expression_text)) return 2;

  using symbol_table_type = exprtk::symbol_table<double>;
  using expression_type = exprtk::expression<double>;
  using parser_type = exprtk::parser<double>;

  symbol_table_type symbols;
  symbols.add_constant("pi", std::acos(-1.0));
  symbols.add_constant("e", std::exp(1.0));

  expression_type expression;
  expression.register_symbol_table(symbols);

  parser_type parser;
  parser.settings()
      .disable_all_control_structures()
      .disable_all_assignment_ops()
      .disable_local_vardef();

  if (!parser.compile(expression_text, expression)) return 2;

  const double result = expression.value();
  if (!std::isfinite(result)) return 2;

  std::cout << format_result(result) << '\n';
  return 0;
}
