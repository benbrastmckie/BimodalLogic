rsp_debug_dump() {
  local u t
  for u in "${UNIT_ROOTS[@]}"; do
    echo "DBG unit root=$u comp=$(comp_find $u) tasks=[${UNIT_TASKS[$u]}] base_of=[${UNIT_BASE_OF[$u]:-}] end=${UNIT_END[$u]:0:10} npaths=$(printf '%s\n' "${UNIT_PATHS[$u]}" | grep -c .)" >&2
    for t in ${UNIT_TASKS[$u]}; do echo "DBG   task $t deps=[$(echo ${TASK_DEPS[$t]:-})] noproof=${TASK_NOPROOF[$t]} shared=[$(echo ${TASK_SHARED[$t]:-} | cut -c1-300)]" >&2; done
  done
}
