#
# Copyright © 2026 James Carman
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.
#
"""A stand-in for a throttling Maven Central: HTTP 429 three times, then on to the real one."""

from http.server import BaseHTTPRequestHandler, HTTPServer

THROTTLED = 3
CENTRAL = "https://repo.maven.apache.org/maven2"


class Throttle(BaseHTTPRequestHandler):
    seen = 0

    def do_GET(self):
        Throttle.seen += 1
        if Throttle.seen <= THROTTLED:
            self.send_response(429)
        else:
            self.send_response(302)
            self.send_header("Location", CENTRAL + self.path)
        self.send_header("Content-Length", "0")
        self.end_headers()


HTTPServer(("127.0.0.1", 8429), Throttle).serve_forever()
