import { useCallback, useState } from "react";
import { FaChevronRight, FaUserFriends } from "react-icons/fa";
import { PeopleList } from "@/features/social/components/PeopleList";
import Modal from "@/shared/components/Modal/Modal";
import { fetchHabitPeople } from "../services/habitsApi";
import { peopleDoThis } from "../utils/habitLabels";

interface HabitPeopleProps {
  templateId: string;
  count: number;
}

export function HabitPeople({ templateId, count }: HabitPeopleProps) {
  const [open, setOpen] = useState(false);
  const fetchPage = useCallback((page: number) => fetchHabitPeople(templateId, page), [templateId]);

  if (count === 0) return null;

  return (
    <>
      <button
        type="button"
        onClick={() => setOpen(true)}
        className="self-start flex items-center gap-1.5 py-2 -my-1 text-sm font-semibold text-ui-text hover:text-ui-accent transition-colors cursor-pointer"
      >
        <FaUserFriends size={13} className="text-ui-accent" />
        <span>{peopleDoThis(count)}</span>
        <FaChevronRight size={9} className="text-ui-text-muted" />
      </button>
      {open && (
        <Modal title={peopleDoThis(count)} onClose={() => setOpen(false)} className="sm:w-full sm:max-w-md">
          <PeopleList fetchPage={fetchPage} source="habit" emptyText="No one yet" />
        </Modal>
      )}
    </>
  );
}
