#include <boost/version.hpp>
#include <boost/log/trivial.hpp>
#include <boost/log/utility/setup/console.hpp>
#include <iostream>

static_assert(BOOST_VERSION == 107400, "Expected Boost 1.74.0");

int main()
{
    auto sink = boost::log::add_console_log(std::clog);
    BOOST_LOG_TRIVIAL(info) << "Boost.Log 1.74.0 OK";
    return sink ? 0 : 1;
}
