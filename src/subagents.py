"""
NEXA v5.0 Parallel Sub-Agents & Project Team Engine (5 Parallel Specialist Agents + Coordinator!)
- Uses the SAME NVIDIA Nemotron API key & endpoint concurrently via ThreadPoolExecutor(max_workers=5)
- Safe non-GUI tool sandbox for parallel workers (web_search, web_fetch, workspace files, memory, shell) so
  parallel workers NEVER fight over your mouse cursor!
- Coordinator automatically decomposes complex goals into up to 5 orthogonal parallel subtasks and synthesizes!
"""
import concurrent.futures, json, random, re, threading, time
from typing import Any, Callable, Dict, List, Optional

SAFE_WORKER_TOOLS = {
    "web_search", "web_fetch", "workspace_create_file", "workspace_read_file",
    "workspace_edit_file", "workspace_list_files", "memory_search", "search_past_chats",
    "get_system_info", "read_clipboard", "run_terminal",
}


class SwarmEngine:
    def __init__(self, brain_ref, tools_ref, abort_event: threading.Event, on_status: Callable[[str, str], None], on_swarm_progress: Optional[Callable[[List[Dict[str, str]], bool], None]] = None):
        self.brain = brain_ref
        self.tools = tools_ref
        self.abort_event = abort_event
        self.on_status = on_status
        self.on_swarm_progress = on_swarm_progress or (lambda agents, active: None)

    def _chat_with_retry(self, client, **kwargs):
        """Calls chat.completions.create with exponential backoff + jitter on 429 rate limits."""
        for attempt in range(5):
            if self.abort_event.is_set():
                raise RuntimeError("Aborted by user")
            try:
                return client.chat.completions.create(**kwargs)
            except Exception as e:
                es = str(e).lower()
                is_rate = ("429" in es) or ("rate" in es and "limit" in es) or ("too many requests" in es)
                if is_rate and attempt < 4:
                    time.sleep((0.9 * (2 ** attempt)) + random.uniform(0.1, 0.6))
                    continue
                if ("extra_body" in es or "chat_template_kwargs" in es) and "extra_body" in kwargs:
                    kwargs = dict(kwargs); kwargs.pop("extra_body", None)
                    continue
                raise

    def _run_worker(self, role: str, task: str, max_steps: int = 5) -> Dict[str, str]:
        if self.abort_event.is_set():
            return {"role": role, "output": "(Aborted by user)"}
        client = self.brain.client
        if not client:
            return {"role": role, "output": "Error: NVIDIA API client not configured."}

        schemas = [s for s in self.tools.get_tool_schemas() if s["function"]["name"] in SAFE_WORKER_TOOLS]
        msgs: List[Dict[str, Any]] = [
            {
                "role": "system",
                "content": (
                    f"You are a focused specialist Sub-Agent ({role}) inside Nexa's Project Team (developed by Saad Shareef). "
                    f"Complete your assigned task thoroughly, accurately, and concisely. Use your available tools if needed. "
                    f"Do NOT wrap output in <speak> tags — return crisp structured findings/results for the Coordinator."
                ),
            },
            {"role": "user", "content": task},
        ]

        for _ in range(max_steps):
            if self.abort_event.is_set():
                return {"role": role, "output": "(Aborted by user)"}
            resp = self._chat_with_retry(
                client,
                model=self.brain.model,
                messages=msgs,
                tools=schemas,
                tool_choice="auto",
                temperature=0.5,
                top_p=0.95,
                max_tokens=4096,
                extra_body={"chat_template_kwargs": {"enable_thinking": False}},
            )
            msg = resp.choices[0].message
            tcs = msg.tool_calls or []
            if tcs:
                msgs.append({
                    "role": "assistant",
                    "content": msg.content,
                    "tool_calls": [{"id": tc.id, "type": "function", "function": {"name": tc.function.name, "arguments": tc.function.arguments}} for tc in tcs],
                })
                for tc in tcs:
                    if self.abort_event.is_set(): return {"role": role, "output": "(Aborted)"}
                    fn = tc.function.name
                    if fn not in SAFE_WORKER_TOOLS:
                        out = f"Tool '{fn}' restricted in parallel worker."
                    else:
                        try: args = json.loads(tc.function.arguments or "{}")
                        except Exception: args = {}
                        try: out = self.tools.execute_tool(fn, args).get("text", "Done.")
                        except Exception as e: out = f"Tool error: {e}"
                    msgs.append({"role": "tool", "tool_call_id": tc.id, "name": fn, "content": str(out)[:5000]})
                continue
            return {"role": role, "output": (msg.content or "").strip()[:6000]}
        return {"role": role, "output": "Worker reached step limit."}

    def spawn_subagent(self, role: str, task: str) -> str:
        self.on_status("vision", f"Sub-Agent: {role[:22]}...")
        self.on_swarm_progress([{"role": role or "Specialist", "task": task, "status": "working"}], True)
        try:
            res = self._run_worker(role or "Specialist", task)
        finally:
            self.on_swarm_progress([], False)
        return f"### Sub-Agent [{res['role']}] Result:\n{res['output']}"

    def launch_swarm(self, goal: str, subtasks: Optional[List[Dict[str, str]]] = None) -> str:
        """Project Team: decomposes goal & executes up to 5 parallel specialist sub-agents concurrently!"""
        self.on_status("vision", "Swarm Coordinator planning 5 agents...")
        tasks_list: List[Dict[str, str]] = []

        if subtasks and isinstance(subtasks, list):
            for i, item in enumerate(subtasks[:5]):
                if isinstance(item, dict):
                    tasks_list.append({"role": item.get("role", f"Agent-{i+1}"), "task": item.get("task", str(item))})
                else:
                    tasks_list.append({"role": f"Agent-{i+1}", "task": str(item)})
        else:
            # Coordinator auto-decomposes goal into 5 parallel specialist angles!
            try:
                plan_resp = self._chat_with_retry(
                    self.brain.client,
                    model=self.brain.model,
                    messages=[
                        {"role": "system", "content": "Decompose the user's goal into 5 independent parallel specialist subtasks. Return ONLY a valid JSON array of objects: [{\"role\":\"...\",\"task\":\"...\"}]."},
                        {"role": "user", "content": goal},
                    ],
                    temperature=0.4,
                    max_tokens=1024,
                    extra_body={"chat_template_kwargs": {"enable_thinking": False}},
                )
                raw = plan_resp.choices[0].message.content or ""
                m = re.search(r"\[[\s\S]*\]", raw)
                if m:
                    parsed = json.loads(m.group(0))
                    for i, it in enumerate(parsed[:5]):
                        tasks_list.append({"role": str(it.get("role", f"Agent-{i+1}")), "task": str(it.get("task", goal))})
            except Exception:
                pass

        if not tasks_list:
            tasks_list = [
                {"role": "Architect", "task": f"Design the overall architecture & plan for: {goal}"},
                {"role": "Researcher", "task": f"Gather key live facts, references, or best practices for: {goal}"},
                {"role": "Builder", "task": f"Draft core implementation / concrete details for: {goal}"},
                {"role": "Edge-Case Reviewer", "task": f"Identify pitfalls, bugs, or missing edge cases for: {goal}"},
                {"role": "Optimizer", "task": f"Propose performance, UX, and polish improvements for: {goal}"},
            ]

        n_agents = len(tasks_list)
        agent_states = [{"role": t["role"], "task": t["task"], "status": "working"} for t in tasks_list]
        self.on_swarm_progress(list(agent_states), True)
        self.on_status("vision", f"Project Team: 0/{n_agents} agents done...")
        results = [None] * n_agents
        done_count = 0
        lock = threading.Lock()

        def _exec(idx: int, item: Dict[str, str]):
            nonlocal done_count
            r = self._run_worker(item["role"], item["task"])
            with lock:
                results[idx] = r
                done_count += 1
                agent_states[idx] = {"role": item["role"], "task": item["task"], "status": "done"}
                self.on_swarm_progress(list(agent_states), True)
                self.on_status("vision", f"Project Team: {done_count}/{n_agents} agents done...")

        try:
            with concurrent.futures.ThreadPoolExecutor(max_workers=5) as pool:
                futs = [pool.submit(_exec, i, t) for i, t in enumerate(tasks_list)]
                concurrent.futures.wait(futs)
        finally:
            self.on_swarm_progress(list(agent_states), False)

        blocks = [f"### [{r['role']}]\n{r['output']}" for r in results if r]
        return f"Project Team Completed ({n_agents} parallel sub-agents for '{goal}'):\n\n" + "\n\n---\n\n".join(blocks)

